import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/git_connection.dart';
import 'package:tasukami/libgit2_backend.dart';
import 'package:tasukami_core/tasukami_core_io.dart';
import 'package:tasukami_git/backend_checks.dart';
import 'package:tasukami_git/tasukami_git.dart';

// Merging is checked in tasukami_git. Here the same scenarios check that
// libgit2 does what the `git` program does.
void main() {
  late Directory dir;
  final backend = Libgit2Backend(
    GitConnection(
      access: () async =>
          (sshKey: null, savedKey: () async => null, token: () async => null),
    ),
  );

  String git(String directory, List<String> arguments) {
    final result = Process.runSync(
      'git',
      ['-c', 'commit.gpgSign=false', ...arguments],
      workingDirectory: p.join(dir.path, directory),
      environment: {
        for (final role in ['AUTHOR', 'COMMITTER']) ...{
          'GIT_${role}_NAME': 'Test',
          'GIT_${role}_EMAIL': 'test@example.com',
        },
      },
      // On Windows, the encoding of the system is used by default.
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    if (result.exitCode != 0) fail('git $arguments: ${result.stderr}');
    return '${result.stdout}'.trim();
  }

  File file(String device, [String name = 'TODO.txt']) =>
      File(p.join(dir.path, device, name));
  String read(String device, [String name = 'TODO.txt']) =>
      file(device, name).readAsStringSync();

  List<String> pathsOf(String device) => [
    file(device).path,
    file(device, 'DONE.txt').path,
  ];
  GitSyncProvider provider(String device) =>
      GitSyncProvider(pathsOf(device), backend: backend);
  GitSetup setup(String device) => GitSetup(
    pathsOf(device),
    ignored: [file(device, 'config.toml').path],
    backend: backend,
  );
  Future<SyncState> sync(String device) async =>
      (await provider(device).sync()).state;

  Matcher throwsSync(String text) => throwsA(
    isA<SyncException>().having((e) => e.message, 'message', contains(text)),
  );

  void clone(String device) {
    git('', ['clone', '--quiet', 'remote.git', device]);
    git(device, ['config', 'user.name', device]);
    git(device, ['config', 'user.email', '$device@example.com']);
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('tasukami_libgit2_');
    git('', ['init', '--quiet', '--bare', '-b', 'main', 'remote.git']);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  group('does the same as the git program:', () {
    gitBackendChecks.forEach((name, check) => test(name, () => check(backend)));
  });

  group('synchronization', () {
    setUp(() {
      clone('laptop');
      git('laptop', ['checkout', '--quiet', '-B', 'main']);
      file('laptop').writeAsStringSync('One\nTwo\n');
      git('laptop', ['add', '.']);
      git('laptop', ['commit', '--quiet', '-m', 'Start']);
      git('laptop', ['push', '--quiet', '-u', 'origin', 'main']);
      clone('phone');
    });

    test('merges changes of both devices', () async {
      expect((await provider('laptop').status()).state, SyncState.synced);
      file('laptop').writeAsStringSync('One\nКупить молоко 🐈\n');
      file('laptop', 'DONE.txt').writeAsStringSync('x Готово\n');
      file('phone').writeAsStringSync('x One\nTwo\nТелефон\n');
      expect((await provider('laptop').status()).state, SyncState.pending);

      for (final device in ['laptop', 'phone', 'laptop']) {
        expect(await sync(device), SyncState.synced);
        expect((await provider(device).status()).state, SyncState.synced);
      }
      expect(file('phone').readAsLinesSync().toSet(), {
        'x One',
        'Купить молоко 🐈',
        'Телефон',
      });
      expect(read('laptop'), read('phone'));
      expect(read('phone', 'DONE.txt'), 'x Готово\n');

      // The program must see the same.
      for (final device in ['laptop', 'phone']) {
        expect(git(device, ['status', '--porcelain']), isEmpty);
        git(device, ['fsck', '--strict']);
      }
      expect(
        git('remote.git', ['show', 'main:TODO.txt']),
        read('phone').trim(),
      );
      expect(git('phone', ['rev-list', '--merges', 'HEAD']), isEmpty);
      expect(
        git('phone', ['log', '-1', '--format=%an: %s']),
        'phone: ${provider('phone').message}',
      );
      expect(
        git('phone', ['for-each-ref', 'refs/tasukami']),
        isEmpty,
        reason: 'temporary',
      );

      // Nothing is committed without changes.
      final head = git('phone', ['rev-parse', 'HEAD']);
      expect(await sync('phone'), SyncState.synced);
      expect(git('phone', ['rev-parse', 'HEAD']), head);
    });

    test('shows the last commits', () async {
      final root = p.join(dir.path, 'laptop');
      expect(await Libgit2Backend.lastCommits(root, 5), hasLength(1));
      for (var i = 0; i < 6; i++) {
        file('laptop').writeAsStringSync('Задача $i\n');
        await sync('laptop');
      }
      final commits = await Libgit2Backend.lastCommits(root, 5);
      expect([
        for (final commit in commits) commit.id,
      ], git('laptop', ['log', '-5', '--format=%H']).split('\n'));
      expect(commits.first.title, provider('laptop').message);
      expect(commits.first.author, 'laptop');
      final age = DateTime.now().difference(commits.first.time);
      expect(age.inMinutes, 0);

      git('', ['init', '--quiet', 'empty']);
      final empty = p.join(dir.path, 'empty');
      expect(await Libgit2Backend.lastCommits(empty, 5), isEmpty);
    });

    test('does not touch other files', () async {
      file('laptop', 'staged').writeAsStringSync('1');
      git('laptop', ['add', 'staged']);
      file('laptop', 'new').writeAsStringSync('2');
      file('laptop').writeAsStringSync('One\n');
      expect(await sync('laptop'), SyncState.synced);
      expect(git('laptop', ['status', '--porcelain']).split('\n'), [
        'A  staged',
        '?? new',
      ]);
    });

    test('receives and removes other files', () async {
      file('laptop', 'a/[n]otes')
        ..createSync(recursive: true)
        ..writeAsStringSync('1');
      git('laptop', ['add', '.']);
      git('laptop', ['commit', '--quiet', '-m', 'Notes']);
      await sync('laptop');
      file('phone').writeAsStringSync('One\nTwo\nPhone\n');
      await sync('phone');
      expect(read('phone', 'a/[n]otes'), '1');
      expect(git('phone', ['status', '--porcelain']), isEmpty);

      await sync('laptop');
      git('laptop', ['rm', '--quiet', 'a/[n]otes']);
      git('laptop', ['commit', '--quiet', '-m', 'Remove']);
      await sync('laptop');
      await sync('phone');
      expect(file('phone', 'a/[n]otes').existsSync(), isFalse);
      expect(git('phone', ['status', '--porcelain']), isEmpty);
    });

    test('changes nothing if other files prevent it', () async {
      file('laptop', 'notes').writeAsStringSync('laptop');
      git('laptop', ['add', '.']);
      git('laptop', ['commit', '--quiet', '-m', 'Notes']);
      await sync('laptop');
      final sent = git('laptop', ['rev-parse', 'HEAD']);

      const tasks = 'One\nTwo\nPhone\n';
      file('phone').writeAsStringSync(tasks);
      file('phone', 'notes').writeAsStringSync('phone');
      await expectLater(sync('phone'), throwsSync('changes of other files'));
      git('phone', ['add', 'notes']);
      git('phone', ['commit', '--quiet', '-m', 'Notes']);
      await expectLater(sync('phone'), throwsSync('(notes)'));

      expect(read('phone'), tasks);
      expect(read('phone', 'notes'), 'phone');
      expect(git('remote.git', ['rev-parse', 'main']), sent);
    });

    test('does not replace commits of another device', () async {
      for (final device in ['laptop', 'phone']) {
        file(device).writeAsStringSync('$device\n');
        git(device, ['commit', '--quiet', '-am', device]);
      }
      git('laptop', ['push', '--quiet']);
      final sent = git('laptop', ['rev-parse', 'HEAD']);
      final root = p.join(dir.path, 'phone');
      await expectLater(
        backend.push(root, git('phone', ['rev-parse', 'HEAD'])),
        throwsSync('git push failed'),
      );
      expect(git('remote.git', ['rev-parse', 'main']), sent);
    });

    test('does not continue a merge of the user', () async {
      for (final device in ['laptop', 'phone']) {
        file(device).writeAsStringSync('One\nTwo\n$device\n');
        git(device, ['commit', '--quiet', '-am', device]);
      }
      git('laptop', ['push', '--quiet']);
      git('phone', ['fetch', '--quiet']);
      Process.runSync('git', [
        'merge',
        'origin/main',
      ], workingDirectory: p.join(dir.path, 'phone'));
      expect((await provider('phone').sync()).conflicts, ['TODO.txt']);
      git('phone', ['add', '.']);
      await expectLater(sync('phone'), throwsSync('Finish the merge'));
    });

    test('explains why it is impossible', () async {
      Directory(p.join(dir.path, 'plain')).createSync();
      file('plain').writeAsStringSync('One\n');
      await expectLater(sync('plain'), throwsSync('not in a Git repository'));
      Directory(p.join(dir.path, 'remote.git'))
          .renameSync(p.join(dir.path, 'moved'));
      await expectLater(sync('laptop'), throwsSync('git fetch failed'));
      git('laptop', ['branch', '--unset-upstream']);
      await expectLater(sync('laptop'), throwsSync('no upstream'));
    });
  });

  group('setup', () {
    const author = (name: 'Имя', email: 'me@example.com');
    late String remote;

    setUp(() {
      remote = p.join(dir.path, 'remote.git');
      Directory(p.join(dir.path, 'tasks')).createSync();
      file('tasks', 'config.toml').writeAsStringSync('mine');
    });

    Future<void> expectSynced() async {
      expect(await setup('tasks').isConfigured(), isTrue);
      expect(await sync('tasks'), SyncState.synced);
      expect(git('tasks', ['status', '--porcelain']), isEmpty);
    }

    void send(Map<String, String> files) {
      clone('other');
      git('other', ['checkout', '--quiet', '-B', 'main']);
      files.forEach((name, text) {
        file('other', name)
          ..createSync(recursive: true)
          ..writeAsStringSync(text);
      });
      git('other', ['add', '.']);
      git('other', ['commit', '--quiet', '-m', 'Other']);
      git('other', ['push', '--quiet', '-u', 'origin', 'main']);
    }

    test('sends tasks to an empty repository', () async {
      file('tasks').writeAsStringSync('Задача\n');
      expect(await setup('tasks').isConfigured(), isFalse);
      final state = await setup('tasks').inspect(remote);
      expect((state.isRemoteEmpty, state.branch), (true, 'main'));
      expect(Directory(p.join(dir.path, 'tasks', '.git')).existsSync(), false);

      expect(await setup('tasks').connect(state, author: author), isEmpty);
      expect(git('remote.git', ['show', 'main:TODO.txt']), 'Задача');
      expect(git('remote.git', ['ls-tree', '--name-only', 'main']), 'TODO.txt');
      expect(git('remote.git', ['log', '--format=%an', 'main']), 'Имя');
      await expectSynced();
    });

    test('receives tasks and other files', () async {
      send({'TODO.txt': 'One\n', 'DONE.txt': 'x Zero\n', 'bin/run.sh': 'run'});
      final state = await setup('tasks').inspect(remote);
      expect(state.needsChoice, isFalse);
      await setup('tasks').connect(state, author: author);
      expect(read('tasks'), 'One\n');
      expect(read('tasks', 'bin/run.sh'), 'run');
      await expectSynced();
    });

    test('merges tasks and keeps a copy', () async {
      send({'TODO.txt': 'One\nTwo\n'});
      file('tasks').writeAsStringSync('One\nThree\n');
      final state = await setup('tasks').inspect(remote);
      expect(state.needsChoice, isTrue);
      expect(
        await setup('tasks')
            .connect(state, source: TaskSource.merged, author: author),
        ['TODO.txt.bak'],
      );
      expect(file('tasks').readAsLinesSync().toSet(), {'One', 'Two', 'Three'});
      await expectSynced();
    });

    test('sends an existing repository', () async {
      git('tasks', ['init', '--quiet', '-b', 'work']);
      file('tasks').writeAsStringSync('One\n');
      git('tasks', ['add', 'TODO.txt']);
      await expectLater(
        setup('tasks').address(),
        throwsSync('Commit or unstage'),
      );
      git('tasks', ['commit', '--quiet', '-m', 'Mine']);
      final state = await setup('tasks').inspect(remote);
      await setup('tasks').connect(state, author: author);
      expect(git('remote.git', ['log', '--format=%s', 'work']), 'Mine');
      await expectSynced();
    });

    test('changes nothing if it is impossible', () async {
      file('tasks').writeAsStringSync('Mine\n');
      await expectLater(
        setup('tasks').inspect(p.join(dir.path, 'missing.git')),
        throwsSync('git ls-remote failed'),
      );
      final state = await setup('tasks').inspect(remote);
      send({'TODO.txt': 'Other\n'});
      await expectLater(
        setup('tasks').connect(state, author: author),
        throwsSync('has been changed'),
      );
      expect(Directory(p.join(dir.path, 'tasks', '.git')).existsSync(), false);
      expect(read('tasks'), 'Mine\n');

      git('', ['init', '--quiet']);
      await expectLater(setup('tasks').address(), throwsSync('inside another'));
    });
  });
}
