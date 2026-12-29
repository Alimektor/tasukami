import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/main.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/share_settings_tile.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/task_store_provider.dart';

// There must be only one test in this file. FileTaskStore has one queue for all
// files, and it would wait for the previous test, whose fake time has stopped.
void main() {
  late Directory home;
  late String remote;

  File file(String name) => File(p.join(home.path, name));
  String git(List<String> arguments) {
    final result = Process.runSync('git', ['-C', remote, ...arguments]);
    if (result.exitCode != 0) fail('git $arguments: ${result.stderr}');
    return '${result.stdout}'.trim();
  }

  setUp(() {
    home = Directory.systemTemp.createTempSync('tasukami_sync_');
    remote = p.join(home.path, 'remote.git');
    Process.runSync('git', ['init', '--quiet', '--bare', '-b', 'main', remote]);
    file('todo/TODO.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync('Задача\n');
    file('.config/tasukami/config.toml')
      ..createSync(recursive: true)
      ..writeAsStringSync("todo_file = '~/todo/TODO.txt'\n");
  });
  tearDown(() => home.deleteSync(recursive: true));

  /// Waits for files and another isolate, which do not use the fake time.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 500 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      finder,
      findsWidgets,
      reason:
          'There are only: '
          '${tester.widgetList<Text>(find.byType(Text)).map((e) => e.data)}',
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await waitFor(tester, finder);
    await tester.ensureVisible(finder);
    // A page or a message can be moving.
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(finder);
    await tester.pump();
  }

  testWidgets('shares filters with other devices', (tester) async {
    void inTodo(List<String> arguments) {
      final result = Process.runSync('git', [
        '-C',
        p.join(home.path, 'todo'),
        '-c',
        'commit.gpgSign=false',
        ...arguments,
      ]);
      if (result.exitCode != 0) fail('git $arguments: ${result.stderr}');
    }

    inTodo(['init', '--quiet', '-b', 'main']);
    inTodo(['config', 'user.name', 'Test']);
    inTodo(['config', 'user.email', 'test@example.com']);
    inTodo(['remote', 'add', 'origin', remote]);
    inTodo(['add', '.']);
    inTodo(['commit', '--quiet', '-m', 'Start']);
    inTodo(['push', '--quiet', '-u', 'origin', 'main']);
    final config = file('.config/tasukami/config.toml')
      ..writeAsStringSync(
        "todo_file = '~/todo/TODO.txt'\n[sync]\nproviders = ['git']\n"
        "[filters]\nWork = '@work'\n",
      );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          environmentProvider.overrideWith((ref) => {'HOME': home.path}),
        ],
        child: const TasukamiApp(),
      ),
    );
    await waitFor(tester, find.text('Задача'));
    Navigator.of(tester.element(find.text('Задача'))).push(
      MaterialPageRoute<void>(
        builder: (context) => const Scaffold(
          body: SingleChildScrollView(child: ShareSettingsTile()),
        ),
      ),
    );
    await tap(tester, find.text('Share Settings'));
    await waitFor(tester, find.textContaining('filters.Work'));
    await tap(tester, find.widgetWithText(TextButton, 'Share'));
    await waitFor(
      tester,
      find.text('Saved filters are the same on all devices'),
    );
    expect(config.readAsStringSync(), isNot(contains('Work')));
    final shared = file('todo/tasukami.toml');
    expect(shared.readAsStringSync(), contains("Work = '@work'"));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TasukamiApp)),
    );
    Future<void> sync() async {
      final previous = container.read(syncProvider).syncedAt;
      unawaited(container.read(syncProvider.notifier).sync());
      for (
        var i = 0;
        i < 500 && container.read(syncProvider).syncedAt == previous;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(container.read(syncProvider).error, isNull);
      expect(container.read(syncProvider).syncedAt, isNot(previous));
    }

    await sync();
    expect(git(['show', 'main:tasukami.toml']), contains("Work = '@work'"));

    // Another device adds a filter.
    final other = p.join(home.path, 'other');
    Process.runSync('git', ['clone', '--quiet', remote, other]);
    final theirs = File(p.join(other, 'tasukami.toml'));
    theirs.writeAsStringSync(
      "${theirs.readAsStringSync()}Home = '@home'\n[stats]\nrate = 1\n",
    );
    for (final arguments in [
      ['add', '.'],
      ['commit', '--quiet', '-m', 'Other'],
      ['push', '--quiet'],
    ]) {
      final result = Process.runSync('git', [
        '-C',
        other,
        '-c',
        'user.name=Other',
        '-c',
        'user.email=other@example.com',
        '-c',
        'commit.gpgSign=false',
        ...arguments,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    }
    await sync();
    expect(
      container.read(savedFiltersProvider).value!.map((filter) => filter.name),
      ['Work', 'Home'],
    );
    await waitFor(tester, find.textContaining('"stats"'));
  }, skip: Platform.isWindows);
}
