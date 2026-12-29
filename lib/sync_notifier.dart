import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/git_connection.dart';
import 'package:tasukami/known_hosts.dart';
import 'package:tasukami/libgit2_backend.dart';
import 'package:tasukami/secret_store.dart';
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
        sshKey: ref.read(settingsProvider).sshKey,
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

/// The state of synchronization since the application was started.
typedef SyncInfo = ({bool isRunning, DateTime? syncedAt, String? error});

final syncProvider = NotifierProvider<SyncNotifier, SyncInfo>(SyncNotifier.new);

class SyncNotifier extends Notifier<SyncInfo> {
  @override
  SyncInfo build() => (isRunning: false, syncedAt: null, error: null);

  /// Sends and receives tasks. Changes of tasks wait until it ends.
  ///
  /// Returns a message for the user if it failed, or `null` otherwise.
  Future<String?> sync() async {
    if (state.isRunning) return null;
    state = (isRunning: true, syncedAt: state.syncedAt, error: null);
    String? error;
    try {
      final providers = await ref.read(syncProvidersProvider.future);
      final tasks = ref.read(taskListProvider.notifier);
      for (final provider in providers) {
        error = await tasks.sync(provider);
        if (error != null) break;
      }
    } catch (failure) {
      error = messageOf(failure);
    }
    if (ref.mounted) {
      state = (
        isRunning: false,
        syncedAt: error == null ? DateTime.now() : state.syncedAt,
        error: error,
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
