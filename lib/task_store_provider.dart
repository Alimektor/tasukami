import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

/// Paths to files with tasks and with completed tasks.
typedef TaskFiles = ({String todo, String done});

/// Variables that select the config, see [TasukamiConfig].
///
/// On desktop the config is shared with `tasu`. On mobile everything is in the
/// private directory of the application.
final environmentProvider = FutureProvider<Map<String, String>>((ref) async {
  if (isDesktop) return Platform.environment;
  final directory = await getApplicationSupportDirectory();
  return {...Platform.environment, 'XDG_CONFIG_HOME': directory.path};
}, retry: neverRetry);

/// Files from the config. Invalidate it after changing them.
final filesProvider = FutureProvider<TaskFiles>((ref) async {
  final environment = await ref.watch(environmentProvider.future);
  final todo = todoPathOf(environment);
  return (todo: todo, done: donePathOf(environment, todo));
}, retry: neverRetry);

/// Where tasks are stored. Tests override it with a `MemoryTaskStore`.
final taskStoreProvider = FutureProvider<TaskStore>((ref) async {
  final files = await ref.watch(filesProvider.future);
  return FileTaskStore.fromPath(files.todo);
}, retry: neverRetry);

/// Where completed tasks are moved.
final archiveStoreProvider = FutureProvider<TaskStore>((ref) async {
  final files = await ref.watch(filesProvider.future);
  return FileTaskStore.fromPath(files.done);
}, retry: neverRetry);

/// The config with saved filters.
final configStoreProvider = FutureProvider<TaskStore>((ref) async {
  final environment = await ref.watch(environmentProvider.future);
  // Otherwise a new config would have only filters and no "todo_file".
  TasukamiConfig.createDefault(environment);
  return FileTaskStore.fromPath(
    TasukamiConfig.pathOf(environment) ?? _failNoHome(),
  );
}, retry: neverRetry);

/// Where settings for all devices are, next to tasks. The file can be missing.
/// It is `null` if tasks are not in the usual place.
final sharedStoreProvider = FutureProvider<TaskStore?>((ref) async {
  final environment = await ref.watch(environmentProvider.future);
  final files = await ref.watch(filesProvider.future);
  final path = TasukamiConfig.load(environment).sharedFileFor(files.todo);
  return path == null ? null : FileTaskStore.fromPath(path);
}, retry: neverRetry);

final bool isDesktop =
    Platform.isMacOS || Platform.isLinux || Platform.isWindows;

/// Whether only this application uses the directory with tasks. Then it can
/// delete the repository there. On desktop, the repository belongs to the user.
final isPrivateDirectoryProvider = Provider<bool>((ref) => !isDesktop);

Never _failNoHome() =>
    throw const ConfigException('The home directory is not found');

/// Returns the path to the file with tasks.
///
/// Without "todo_file" in the config, or without the config itself, this is
/// TODO.txt next to it, which is also the default of `tasu`.
///
/// Throws a [ConfigException] if the config is invalid.
String todoPathOf(Map<String, String> environment) {
  final configPath = TasukamiConfig.pathOf(environment) ?? _failNoHome();
  return TasukamiConfig.load(environment).todoFile ??
      p.join(p.dirname(configPath), 'TODO.txt');
}

/// Returns the path to the file for completed tasks.
///
/// Without "done_file" in the config, this is DONE.txt next to [todo], or
/// done.txt for todo.txt, as in `tasu`.
String donePathOf(Map<String, String> environment, String todo) {
  final name = p.basename(todo) == 'todo.txt' ? 'done.txt' : 'DONE.txt';
  return TasukamiConfig.load(environment).doneFile ??
      p.join(p.dirname(todo), name);
}

/// Turns off automatic retries of Riverpod: an invalid config or a merge
/// conflict must be fixed by the user first.
Duration? neverRetry(int retryCount, Object error) => null;
