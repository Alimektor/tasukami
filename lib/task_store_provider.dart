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
  return FileTaskStore.fromPath(
    _isDesktop
        ? todoPathOf(Platform.environment)
        : await _privatePathOf('TODO.txt'),
  );
}, retry: neverRetry);

/// The config with saved filters. It is shared with `tasu` on desktop.
final configStoreProvider = FutureProvider<TaskStore>((ref) async {
  if (!_isDesktop) {
    return FileTaskStore.fromPath(await _privatePathOf('config.toml'));
  }
  // Otherwise a new config would have only filters and no "todo_file".
  TasukamiConfig.createDefault(Platform.environment);
  return FileTaskStore.fromPath(
    TasukamiConfig.pathOf(Platform.environment) ?? _failNoHome(),
  );
}, retry: neverRetry);

final bool _isDesktop =
    Platform.isMacOS || Platform.isLinux || Platform.isWindows;

Future<String> _privatePathOf(String name) async =>
    p.join((await getApplicationSupportDirectory()).path, name);

Never _failNoHome() =>
    throw const ConfigException('The home directory is not found');

/// Returns the path to the file with tasks on desktop.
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

/// Turns off automatic retries of Riverpod: an invalid config or a merge
/// conflict must be fixed by the user first.
Duration? neverRetry(int retryCount, Object error) => null;
