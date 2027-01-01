import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/error_message.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

void main() {
  late MemoryTaskStore store;

  Future<ProviderContainer> open(String text) async {
    store = MemoryTaskStore(text);
    final container = ProviderContainer.test(
      overrides: [taskStoreProvider.overrideWith((ref) => store)],
    );
    container.listen(sectionsProvider, (_, _) {});
    await container.read(taskListProvider.future);
    return container;
  }

  List<TaskEntry> entriesOf(ProviderContainer container) => [
    for (final section in container.read(sectionsProvider)) ...section.entries,
  ];

  List<String> linesOf(ProviderContainer container) => [
    for (final entry in entriesOf(container)) entry.line,
  ];

  test('sorts by due date, completed tasks last', () async {
    final container = await open('x Done\nNo date\nLater due:2099-01-01\n');
    expect(linesOf(container), ['Later due:2099-01-01', 'No date', 'x Done']);
  });

  test('returns an error and shows the current tasks', () async {
    final container = await open('Read\n');
    final entry = entriesOf(container).single;
    store.text = 'Write\n';

    final tasks = container.read(taskListProvider.notifier);
    expect(await tasks.edit(entry, 'Read a book'), contains('changed'));
    expect(store.text, 'Write\n');
    expect(linesOf(container), ['Write']);
  });

  test('toggles a task once at a time', () async {
    const line = 'Run rec:1d due:2026-01-01';
    final container = await open('$line\n');
    final tasks = container.read(taskListProvider.notifier);
    final entry = entriesOf(container).single;

    final results = await Future.wait([
      tasks.toggle(entry),
      tasks.toggle(entry),
    ]);
    expect(results, [null, null]);
    expect(linesOf(container), hasLength(2));

    final completed = entriesOf(container).last;
    expect(await tasks.toggle(completed), isNull);
    expect(store.text, '$line\n');
  });

  test('looks for the file again after an error, but not by itself', () async {
    var count = 0;
    final container = ProviderContainer.test(
      overrides: [
        taskStoreProvider.overrideWith((ref) {
          if (count++ == 0) throw const ConfigException('Invalid config');
          return MemoryTaskStore('Read\n');
        }),
      ],
    );
    container.listen(taskListProvider, (_, _) {});
    await expectLater(
      container.read(taskListProvider.future),
      throwsA(isA<ConfigException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(count, 1);
    expect(
      messageOf(container.read(taskListProvider).error!),
      'Invalid config',
    );

    await container.read(taskListProvider.notifier).refresh();
    await container.read(taskListProvider.future);
    expect(count, 2);
    expect(linesOf(container), ['Read']);
  });

  test('explains errors of files', () {
    final path = '${Directory.systemTemp.path}/missing/TODO.txt';
    String messageOfReading() {
      try {
        return File(path).readAsStringSync();
      } catch (error) {
        return messageOf(error);
      }
    }

    expect(messageOfReading(), startsWith('Cannot access $path: '));
    expect(messageOfReading(), isNot(contains('Exception')));
    expect(
      messageOf(const FileSystemException('Failed to decode', 'TODO.txt')),
      'Cannot access TODO.txt: Failed to decode',
    );
  });
}
