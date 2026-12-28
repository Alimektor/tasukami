import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:toml/toml.dart';

class ConfigException implements Exception {
  final String message;

  const ConfigException(this.message);

  @override
  String toString() => message;
}

/// Returns the path to the file with tasks from "config.toml" of `tasu`.
///
/// The rules must be the same as in tasukami-cli. Without the config or
/// "todo_file" in it, this is TODO.txt next to the config, which is also the
/// default of `tasu`.
///
/// Throws a [ConfigException] if the config is invalid. Unknown keys are
/// errors too: a typo must not silently select another file with tasks.
String todoPathOf(Map<String, String> environment) {
  final home = _homeOf(environment);
  final xdg = environment['XDG_CONFIG_HOME'];
  final String directory;
  // Relative paths must be ignored according to the XDG specification.
  if (xdg != null && p.isAbsolute(xdg)) {
    directory = p.join(xdg, 'tasukami');
  } else if (home != null) {
    directory = p.join(home, '.config', 'tasukami');
  } else {
    throw const ConfigException('The home directory is not found');
  }

  final path = p.join(directory, 'config.toml');
  final file = File(path);
  final Map<String, dynamic> values;
  try {
    values = file.existsSync()
        ? TomlDocument.parse(file.readAsStringSync()).toMap()
        : const {};
  } on TomlException catch (error) {
    throw ConfigException('Invalid $path: $error');
  }
  for (final MapEntry(:key, :value) in values.entries) {
    if (key != 'todo_file' && key != 'done_file') {
      throw ConfigException('Invalid $path: unknown key "$key"');
    }
    if (value is! String || value.trim().isEmpty) {
      throw ConfigException('Invalid $path: "$key" must be a path');
    }
  }

  final todoFile = values['todo_file'] as String? ?? 'TODO.txt';
  // A relative path starts from the directory of the config.
  return p.normalize(p.join(directory, _expandHome(todoFile, home)));
}

String _expandHome(String path, String? home) {
  if (home == null) return path;
  if (path == '~') return home;
  if (path.startsWith('~/') || path.startsWith(r'~\')) {
    return p.join(home, path.substring(2));
  }
  return path;
}

String? _homeOf(Map<String, String> environment) {
  for (final name in ['HOME', 'USERPROFILE']) {
    final value = environment[name];
    if (value != null && value.isNotEmpty) return value;
  }
  return null;
}
