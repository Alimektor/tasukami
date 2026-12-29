import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/git_connection.dart';
import 'package:tasukami/known_hosts.dart';
import 'package:tasukami/libgit2_backend.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/secret_store.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/ssh_key.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';
import 'package:tasukami_git/tasukami_git.dart';

/// Works with Git. Tests can override it.
final gitBackendProvider = Provider<GitBackend>(
  (ref) => Libgit2Backend(
    GitConnection(
      access: () async => (
        sshKey: ref.read(sshKeyPathProvider),
        savedKey: () async => isDesktop ? null : await _savedKey(ref),
        token: () => ref.read(secretStoreProvider).read(Secret.token),
      ),
      // On desktop, "~/.ssh/known_hosts" is used, as in `git`.
      hostKeys: isDesktop ? null : ref.watch(knownHostsProvider),
    ),
  ),
);

Future<SshKey?> _savedKey(Ref ref) async {
  final secrets = ref.read(secretStoreProvider);
  final text = await secrets.read(Secret.sshKey);
  if (text == null) return null;
  final passphrase = await secrets.read(Secret.sshPassphrase);
  return (text: text, passphrase: passphrase ?? '');
}

/// Creates a repository for files with tasks.
final gitSetupProvider = FutureProvider<GitSetup>((ref) async {
  // It creates the directory with the config, where tasks are by default.
  await ref.watch(configStoreProvider.future);
  final environment = await ref.watch(environmentProvider.future);
  final files = await ref.watch(filesProvider.future);
  return GitSetup(
    [files.todo, files.done],
    settings: TasukamiConfig.load(environment).sharedFileFor(files.todo),
    ignored: [?TasukamiConfig.pathOf(environment)],
    backend: ref.watch(gitBackendProvider),
  );
}, retry: neverRetry);

/// Whether there is a repository near tasks, even if it is not used now.
final hasRepositoryProvider = FutureProvider.autoDispose<bool>((ref) async {
  final files = await ref.watch(filesProvider.future);
  return _repositoryOf(files).exists();
}, retry: neverRetry);

/// The last commits of the repository with tasks, the newest first. They are
/// read again after synchronization.
final lastCommitsProvider = FutureProvider.autoDispose<List<GitCommit>>((
  ref,
) async {
  ref.watch(syncProvider.select((info) => info.syncedAt));
  final files = await ref.watch(filesProvider.future);
  // On desktop, the file can be a link to a repository.
  final file = File(files.todo);
  if (!await file.exists()) return const [];
  final todo = await file.resolveSymbolicLinks();
  final root = await ref.watch(gitBackendProvider).rootOf(p.dirname(todo));
  return root == null ? const [] : Libgit2Backend.lastCommits(root, 5);
}, retry: neverRetry);

Directory _repositoryOf(TaskFiles files) =>
    Directory(p.join(p.dirname(files.todo), '.git'));

/// Providers from the "sync" table of the config, in their order. There are
/// none if synchronization is not configured.
final syncProvidersProvider = FutureProvider<List<SyncProvider>>((ref) async {
  final environment = await ref.watch(environmentProvider.future);
  final files = await ref.watch(filesProvider.future);
  final backend = ref.watch(gitBackendProvider);
  final setting = AppSettings.commitMessage;
  final message = '${setting.prefix}${ref.watchSetting(setting)}';
  final config = TasukamiConfig.load(environment);
  return [
    for (final id in config.syncProviders)
      switch (id) {
        'git' => GitSyncProvider(
          [files.todo, files.done],
          settings: config.sharedFileFor(files.todo),
          message: message,
          backend: backend,
        ),
        _ => throw ConfigException(
          'Unknown synchronization provider "$id" in the config',
        ),
      },
  ];
}, retry: neverRetry);

/// The state of synchronization since the application was started. It is not an
/// error to be [isOffline].
typedef SyncInfo = ({
  bool isRunning,
  DateTime? syncedAt,
  bool isOffline,
  String? error,
});

final syncProvider = NotifierProvider<SyncNotifier, SyncInfo>(SyncNotifier.new);

class SyncNotifier extends Notifier<SyncInfo> {
  static const SyncInfo _initial = (
    isRunning: false,
    syncedAt: null,
    isOffline: false,
    error: null,
  );

  Timer? _timer;

  @override
  SyncInfo build() {
    ref.onDispose(() => _timer?.cancel());
    // Waiting changes are not sent if the user has just turned that off.
    ref.listen(
      settingsProvider.select((settings) => settings.of(AppSettings.syncMode)),
      (_, mode) {
        if (mode != SyncMode.automatically) _timer?.cancel();
      },
    );
    return _initial;
  }

  SyncMode get _mode => ref.read(settingsProvider).of(AppSettings.syncMode);

  bool get _isWaiting => _timer?.isActive ?? false;

  /// Is called when the application is opened again. On a computer, that is
  /// every time its window becomes active, so waiting changes still wait.
  ///
  /// Old tasks are archived before synchronization, to be in the same commit.
  /// If it is not configured, they are archived here.
  Future<void> onOpened() async {
    final isOn = await _isOn();
    if (!ref.mounted) return;
    if (isOn == false) {
      try {
        await ref.read(taskListProvider.future);
      } catch (_) {
        return; // The error is shown instead of the list.
      }
      // An error is shown when the user archives tasks with the button.
      if (ref.mounted) await ref.read(taskListProvider.notifier).archiveOld();
      return;
    }
    if (_isWaiting) return;
    if (_mode != SyncMode.manually) await _syncIfOn();
  }

  /// Is `null` if the config is wrong. The error is shown in the side menu.
  Future<bool?> _isOn() async {
    try {
      return (await ref.read(syncProvidersProvider.future)).isNotEmpty;
    } catch (_) {
      return null;
    }
  }

  /// Is called after every change of tasks. Changes are sent together, in one
  /// commit, when the interval since the first of them ends.
  void onChanged() {
    if (_mode != SyncMode.automatically) return;
    final interval = ref.read(settingsProvider).of(AppSettings.syncInterval);
    // The shortest interval starts again, so it does not divide a series.
    if (_isWaiting && interval != SyncInterval.seconds) return;
    _timer?.cancel();
    _timer = Timer(interval.duration, _syncIfOn);
  }

  /// Is called when the application is hidden. A phone can close it at any
  /// moment, so changes are sent now. On a computer it continues to work, and
  /// it is hidden even when another window covers it.
  Future<void> onHidden() async {
    final isPhone = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };
    if (isPhone) await _sendWaiting();
  }

  /// Is called before the application is closed on a computer. It does not wait
  /// for a slow network: changes stay in the file and are sent next time.
  Future<void> onExit() =>
      _sendWaiting().timeout(const Duration(seconds: 5), onTimeout: () {});

  Future<void> _sendWaiting() async {
    if (_isWaiting) await _syncIfOn();
  }

  Future<void> _syncIfOn() async {
    if (await _isOn() != true || !ref.mounted) return;
    if (state.isRunning) return onChanged();
    await sync();
  }

  /// Sends and receives tasks. Changes of tasks wait until it ends.
  ///
  /// Returns a message for the user if it failed, or `null` otherwise.
  Future<String?> sync() async {
    if (state.isRunning) return null;
    _timer?.cancel();
    state = (
      isRunning: true,
      syncedAt: state.syncedAt,
      isOffline: false,
      error: null,
    );
    String? error;
    var isOffline = false;
    try {
      final providers = await ref.read(syncProvidersProvider.future);
      await ref.read(taskListProvider.future);
      final tasks = ref.read(taskListProvider.notifier);
      // Tasks are sent even if they could not be archived.
      if (providers.isNotEmpty) error = await tasks.archiveOld();
      for (final provider in providers) {
        await tasks.sync(provider);
      }
      // Other devices can change shared filters. A problem with them is shown
      // in the settings, because tasks are synchronized.
      if (ref.mounted) await ref.read(savedFiltersProvider.notifier).refresh();
    } catch (failure) {
      error = messageOf(failure);
      isOffline = failure is OfflineException;
    }
    if (ref.mounted) {
      state = (
        isRunning: false,
        syncedAt: error == null ? DateTime.now() : state.syncedAt,
        isOffline: isOffline,
        error: isOffline ? null : error,
      );
    }
    return error;
  }

  /// Writes providers to the config.
  Future<void> setEnabled(bool isEnabled) async {
    await TasukamiConfig.saveSyncProviders(
      await ref.read(environmentProvider.future),
      [if (isEnabled) 'git'],
    );
    ref.invalidate(syncProvidersProvider);
    ref.invalidate(hasRepositoryProvider);
  }

  /// Whether tasks may be only on this device. It is also `true` if that is
  /// unknown, for example if the repository is damaged.
  Future<bool> hasUnsentTasks() async {
    try {
      final files = await ref.read(filesProvider.future);
      final git = ref.read(gitBackendProvider);
      final root = p.dirname(files.todo);
      if (!await _repositoryOf(files).exists()) return true;
      final names = [
        for (final path in [files.todo, files.done])
          p.relative(path, from: root),
      ];
      return await git.hasChanges(root, names) ||
          await git.headOf(root) != await git.upstreamOf(root);
    } catch (_) {
      return true;
    }
  }

  /// Removes the local repository, so another one can be connected. Nothing is
  /// sent. With [deletesTasks], also empties files with tasks and removes their
  /// copies.
  ///
  /// It does not open the repository, so it works even if that is damaged.
  Future<void> disconnect({required bool deletesTasks}) async {
    if (!ref.read(isPrivateDirectoryProvider)) {
      throw StateError('The repository belongs to the user');
    }
    if (state.isRunning) {
      throw const SyncException('Wait until synchronization ends');
    }
    _timer?.cancel();
    state = (isRunning: true, syncedAt: null, isOffline: false, error: null);
    try {
      final files = await ref.read(filesProvider.future);
      // The config goes first, so it never refers to a missing repository.
      await setEnabled(false);
      final repository = _repositoryOf(files);
      if (await repository.exists()) await repository.delete(recursive: true);
      if (deletesTasks) {
        await _deleteTasks(files);
        // Actions with deleted tasks cannot be undone.
        ref.invalidate(taskStoreProvider);
        ref.invalidate(archiveStoreProvider);
      }
    } finally {
      state = _initial;
      ref.invalidate(hasRepositoryProvider);
    }
  }

  /// Files stay, but empty: without them, examples would be added again.
  static Future<void> _deleteTasks(TaskFiles files) async {
    for (final path in [files.todo, files.done]) {
      final store = FileTaskStore.fromPath(path);
      final text = await store.read();
      if (text != null && !await store.replace(text, '')) {
        throw const SyncException('Tasks are being changed. Try again');
      }
      final copy = RegExp(
        '^${RegExp.escape(p.basename(path))}(\\.\\d+)?\\.bak\$',
      );
      final directory = Directory(p.dirname(path));
      if (!await directory.exists()) continue;
      await for (final other in directory.list(followLinks: false)) {
        if (other is File && copy.hasMatch(p.basename(other.path))) {
          await other.delete();
        }
      }
    }
  }
}
