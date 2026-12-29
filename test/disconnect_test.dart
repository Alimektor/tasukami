import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';

// Tests of screens are in another file: after them, the common queue of files
// waits for the fake time.
void main() {
  late Directory home;
  File file(String name) => File(p.join(home.path, name));

  ProviderContainer open({required bool isPrivate}) {
    final container = ProviderContainer(
      overrides: [
        environmentProvider.overrideWith((ref) => {'HOME': home.path}),
        isPrivateDirectoryProvider.overrideWithValue(isPrivate),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    home = Directory.systemTemp.createTempSync('tasukami_disconnect_');
    file('todo/TODO.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync('Задача\n');
    file('todo/.git/HEAD')
      ..createSync(recursive: true)
      ..writeAsStringSync('damaged');
    file('.config/tasukami/config.toml')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        "todo_file = '~/todo/TODO.txt'\n\n[sync]\nproviders = ['git']\n",
      );
    for (final name in ['TODO.txt.bak', 'DONE.txt.1.bak', 'notes.bak']) {
      file('todo/$name').writeAsStringSync('Копия\n');
    }
    file('todo/DONE.txt').writeAsStringSync('x Готово\n');
  });
  tearDown(() => home.deleteSync(recursive: true));

  test('removes a damaged repository and all tasks', () async {
    final container = open(isPrivate: true);
    expect(await container.read(taskListProvider.future), hasLength(1));
    final sync = container.read(syncProvider.notifier);
    expect(await sync.sync(), isNotNull);
    expect(await sync.hasUnsentTasks(), isTrue);

    await sync.disconnect(deletesTasks: true);
    expect(container.read(syncProvider).error, isNull);
    expect(await container.read(syncProvidersProvider.future), isEmpty);
    expect(await container.read(hasRepositoryProvider.future), isFalse);
    // There are no examples too.
    expect(await container.read(taskListProvider.future), isEmpty);
    final names = Directory(p.join(home.path, 'todo'))
        .listSync()
        .map((entity) => p.basename(entity.path));
    expect(names, unorderedEquals(['TODO.txt', 'DONE.txt', 'notes.bak']));
    expect(file('todo/DONE.txt').readAsStringSync(), isEmpty);
  });

  test('does not touch a repository of the user', () async {
    final container = open(isPrivate: false);
    await expectLater(
      container.read(syncProvider.notifier).disconnect(deletesTasks: true),
      throwsStateError,
    );
    expect(file('todo/.git/HEAD').existsSync(), isTrue);
    expect(file('todo/TODO.txt').readAsStringSync(), 'Задача\n');
  });
}
