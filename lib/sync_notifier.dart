import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/git_connection.dart';
import 'package:tasukami/known_hosts.dart';
import 'package:tasukami/libgit2_backend.dart';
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
    ignored: [?TasukamiConfig.pathOf(environment)],
    backend: ref.watch(gitBackendProvider),
  );
}, retry: neverRetry);

/// Providers from the "sync" table of the config, in their order. There are
/// none if synchronization is not configured.
final syncProvidersProvider = FutureProvider<List<SyncProvider>>((ref) async {
  final environment = await ref.watch(environmentProvider.future);
  final files = await ref.watch(filesProvider.future);
  final backend = ref.watch(gitBackendProvider);
  return [
    for (final id in TasukamiConfig.load(environment).syncProviders)
      switch (id) {
        'git' => GitSyncProvider([files.todo, files.done], backend: backend),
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
  /// Several changes in a row are sent together.
  static const delay = Duration(seconds: 5);

  Timer? _timer;

  @override
  SyncInfo build() {
    ref.onDispose(() => _timer?.cancel());
    return (isRunning: false, syncedAt: null, isOffline: false, error: null);
  }

  SyncMode get _mode => ref.read(settingsProvider).of(AppSettings.syncMode);

  /// Is called when the application is opened again.
  Future<void> onOpened() async {
    if (_mode != SyncMode.manually) await _syncIfOn();
  }

  /// Is called after every change of tasks.
  void onChanged() {
    if (_mode != SyncMode.automatically) return;
    _timer?.cancel();
    _timer = Timer(delay, _syncIfOn);
  }

  /// Is called when the application is hidden. It can be closed at any moment,
  /// so changes are sent now.
  Future<void> onHidden() async {
    if (_timer?.isActive ?? false) await _syncIfOn();
  }

  Future<void> _syncIfOn() async {
    try {
      if ((await ref.read(syncProvidersProvider.future)).isEmpty) return;
    } catch (_) {
      return; // The error is shown in the side menu.
    }
    if (!ref.mounted) return;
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
      for (final provider in providers) {
        await tasks.sync(provider);
      }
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
  }
}
