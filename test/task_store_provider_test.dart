import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

void main() {
  late Directory home;
  late Map<String, String> environment;

  setUp(() {
    home = Directory.systemTemp.createTempSync('tasukami_store_');
    environment = {'HOME': home.path};
  });
  tearDown(() => home.deleteSync(recursive: true));

  void write(String text) =>
      File(p.join(home.path, '.config', 'tasukami', 'config.toml'))
        ..createSync(recursive: true)
        ..writeAsStringSync(text);

  test('uses todo_file from the config', () {
    write("todo_file = '~/todo/my.txt'\n");
    expect(todoPathOf(environment), p.join(home.path, 'todo', 'my.txt'));
  });

  test('uses TODO.txt next to the config by default', () {
    final path = p.join(home.path, '.config', 'tasukami', 'TODO.txt');
    expect(todoPathOf(environment), path);
    write("done_file = 'DONE.txt'\n");
    expect(todoPathOf(environment), path);
  });

  test('uses done_file, or a file next to tasks', () {
    String done(String todo) => donePathOf(environment, todo);
    expect(done(p.join('a', 'TODO.txt')), p.join('a', 'DONE.txt'));
    expect(done(p.join('a', 'todo.txt')), p.join('a', 'done.txt'));
    write("done_file = '~/todo/my.txt'\n");
    expect(done(p.join('a', 'TODO.txt')), p.join(home.path, 'todo', 'my.txt'));
  });

  test('rejects an invalid config and an unknown home directory', () {
    write('todo-file = "a"\n');
    expect(() => todoPathOf(environment), throwsA(isA<ConfigException>()));
    expect(() => todoPathOf({}), throwsA(isA<ConfigException>()));
  });
}
