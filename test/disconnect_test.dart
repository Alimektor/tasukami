import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/local_repository.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';
import 'package:tasukami_git/tasukami_git.dart';

/// A repository with one sent commit.
class FakeGit extends Fake implements GitBackend {
  bool isChanged = false;
  String head = 'a';

  @override
  Future<bool> hasChanges(String root, Iterable<String> names) async =>
      isChanged;

  @override
  Future<String?> headOf(String root) async => head;

  @override
  Future<String?> upstreamOf(String root) async => 'a';
}

/// Synchronization that waits for [end].
class SlowSync extends Fake implements SyncProvider {
  final end = Completer<void>();

  @override
  Future<SyncStatus> sync() async {
    await end.future;
    return const SyncStatus.synced();
  }
}

// Tests of screens are in another file: after them, the common queue of files
// waits for the fake time.
void main() {
  late Directory home;
  File file(String name) => File(p.join(home.path, name));

  ProviderContainer open({
    required bool isPrivate,
    GitBackend? git,
    SyncProvider? provider,
  }) {
    final container = ProviderContainer(
      overrides: [
        environmentProvider.overrideWith((ref) => {'HOME': home.path}),
        isPrivateDirectoryProvider.overrideWithValue(isPrivate),
        if (git != null) gitBackendProvider.overrideWithValue(git),
        if (provider != null)
          syncProvidersProvider.overrideWith((ref) => [provider]),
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
    final repository = container.read(localRepositoryProvider);
    expect(await repository.hasUnsentTasks(), isTrue);

    await repository.disconnect(deletesTasks: true);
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
      container.read(localRepositoryProvider).disconnect(deletesTasks: true),
      throwsStateError,
    );
    expect(file('todo/.git/HEAD').existsSync(), isTrue);
    expect(file('todo/TODO.txt').readAsStringSync(), 'Задача\n');
  });

  test('keeps tasks if only the repository is removed', () async {
    final container = open(isPrivate: true);
    await container
        .read(localRepositoryProvider)
        .disconnect(deletesTasks: false);
    expect(Directory(p.join(home.path, 'todo', '.git')).existsSync(), isFalse);
    expect(file('todo/TODO.txt').readAsStringSync(), 'Задача\n');
    expect(file('todo/DONE.txt').readAsStringSync(), 'x Готово\n');
    expect(file('todo/TODO.txt.bak').existsSync(), isTrue);
  });

  test('waits until synchronization ends', () async {
    final provider = SlowSync();
    final container = open(isPrivate: true, provider: provider);
    final sync = container.read(syncProvider.notifier).sync();
    expect(container.read(syncProvider).isRunning, isTrue);
    await expectLater(
      container.read(localRepositoryProvider).disconnect(deletesTasks: true),
      throwsA(isA<SyncException>()),
    );
    expect(container.read(syncProvider).isRunning, isTrue);
    expect(file('todo/.git/HEAD').existsSync(), isTrue);
    provider.end.complete();
    expect(await sync, isNull);
  });

  test(
    'synchronization does not start until the repository is removed',
    () async {
      final container = open(isPrivate: true);
      final states = <bool>[];
      container.listen(syncProvider, (_, info) => states.add(info.isRunning));
      final end = container
          .read(localRepositoryProvider)
          .disconnect(deletesTasks: false);
      expect(container.read(syncProvider).isRunning, isTrue);
      expect(await container.read(syncProvider.notifier).sync(), isNull);
      await end;
      expect(states, [true, false]);
    },
  );

  test('can be tried again after an error', () async {
    final config = file('.config/tasukami/config.toml');
    config.writeAsStringSync('wrong');
    final container = open(isPrivate: true);
    await expectLater(
      container.read(localRepositoryProvider).disconnect(deletesTasks: true),
      throwsA(isA<ConfigException>()),
    );
    expect(container.read(syncProvider).isRunning, isFalse);
    expect(file('todo/.git/HEAD').existsSync(), isTrue);
  });

  test('knows whether everything is sent', () async {
    final git = FakeGit();
    final repository = open(
      isPrivate: true,
      git: git,
    ).read(localRepositoryProvider);
    expect(await repository.hasUnsentTasks(), isFalse);
    git.isChanged = true;
    expect(await repository.hasUnsentTasks(), isTrue);
    git
      ..isChanged = false
      ..head = 'b';
    expect(await repository.hasUnsentTasks(), isTrue);
  });
}
