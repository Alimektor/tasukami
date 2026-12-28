import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/config.dart';

void main() {
  late Directory home;
  late Map<String, String> environment;
  late String directory;

  setUp(() {
    home = Directory.systemTemp.createTempSync('tasukami_config_');
    environment = {'HOME': home.path};
    directory = p.join(home.path, '.config', 'tasukami');
  });
  tearDown(() => home.deleteSync(recursive: true));

  void write(String text) => File(p.join(directory, 'config.toml'))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  Matcher throwsConfig(String text) => throwsA(
    isA<ConfigException>().having((e) => e.message, 'message', contains(text)),
  );

  test('uses TODO.txt next to the config by default', () {
    final path = p.join(directory, 'TODO.txt');
    expect(todoPathOf(environment), path);
    write("done_file = 'DONE.txt'\n");
    expect(todoPathOf(environment), path);
  });

  test('reads todo_file', () {
    final absolute = p.join(home.path, 'tasks', 'TODO.txt');
    for (final (value, expected) in [
      ('~/todo/TODO.txt', p.join(home.path, 'todo', 'TODO.txt')),
      (absolute, absolute),
      ('my.txt', p.join(directory, 'my.txt')),
    ]) {
      write("todo_file = '$value'\ndone_file = 'DONE.txt'\n");
      expect(todoPathOf(environment), expected);
    }
  });

  test('uses XDG_CONFIG_HOME if it is absolute', () {
    final xdg = p.join(home.path, 'xdg');
    expect(
      todoPathOf({...environment, 'XDG_CONFIG_HOME': xdg}),
      p.join(xdg, 'tasukami', 'TODO.txt'),
    );
    expect(
      todoPathOf({...environment, 'XDG_CONFIG_HOME': 'relative'}),
      p.join(directory, 'TODO.txt'),
    );
  });

  test('rejects invalid configs', () {
    write('todo_file = ');
    expect(() => todoPathOf(environment), throwsConfig('Invalid'));
    write('todo-file = "a"');
    expect(() => todoPathOf(environment), throwsConfig('"todo-file"'));
    for (final key in ['todo_file', 'done_file']) {
      for (final value in ['1', '""']) {
        write('$key = $value');
        expect(
          () => todoPathOf(environment),
          throwsConfig('"$key" must be a path'),
        );
      }
    }
    expect(() => todoPathOf({}), throwsConfig('home directory'));
  });
}
