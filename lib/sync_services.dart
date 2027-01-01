import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/git_connection.dart';
import 'package:tasukami/known_hosts.dart';
import 'package:tasukami/libgit2_backend.dart';
import 'package:tasukami/secret_store.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/ssh_key.dart';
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
  return repositoryOf(files).exists();
}, retry: neverRetry);

/// The repository near tasks. It may not exist.
Directory repositoryOf(TaskFiles files) =>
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
