import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

/// Where tasks are stored. Tests override it with a `MemoryTaskStore`.
///
/// This is the same file as in `tasu` on desktop, and TODO.txt in the private
/// directory of the application on mobile.
final taskStoreProvider = FutureProvider<TaskStore>((ref) async {
  if (Platform.isMacOS || Platform.isLinux || Platform.isWindows) {
    return FileTaskStore.fromPath(todoPathOf(Platform.environment));
  }
  final directory = await getApplicationSupportDirectory();
  return FileTaskStore.fromPath('${directory.path}/TODO.txt');
}, retry: neverRetry);

/// Returns the path to the file with tasks on desktop.
///
/// Without "todo_file" in the config, or without the config itself, this is
/// TODO.txt next to it, which is also the default of `tasu`.
///
/// Throws a [ConfigException] if the config is invalid.
String todoPathOf(Map<String, String> environment) {
  final configPath = TasukamiConfig.pathOf(environment);
  if (configPath == null) {
    throw const ConfigException('The home directory is not found');
  }
  return TasukamiConfig.load(environment).todoFile ??
      p.join(p.dirname(configPath), 'TODO.txt');
}

/// Turns off automatic retries of Riverpod: an invalid config or a merge
/// conflict must be fixed by the user first.
Duration? neverRetry(int retryCount, Object error) => null;
