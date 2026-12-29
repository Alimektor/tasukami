import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/last_commits.dart';
import 'package:tasukami/main.dart';
import 'package:tasukami/settings_page.dart';
import 'package:tasukami/task_store_provider.dart';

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
    expect(finder, findsWidgets);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await waitFor(tester, finder);
    await tester.ensureVisible(finder);
    // A page or a message can be moving.
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(finder);
    await tester.pump();
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tap(tester, find.byTooltip('Open filters'));
    await waitFor(tester, find.widgetWithText(ListTile, 'Synchronize'));
  }

  testWidgets('sets up synchronization and sends tasks', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          environmentProvider.overrideWith((ref) => {'HOME': home.path}),
        ],
        child: const TasukamiApp(),
      ),
    );
    await openMenu(tester);
    await tap(tester, find.widgetWithText(ListTile, 'Synchronize'));

    final address = find.byKey(const ValueKey('address'));
    await waitFor(tester, address);
    await tester.enterText(address, p.join(home.path, 'missing.git'));
    await tap(tester, find.text('Check access'));
    await waitFor(tester, find.textContaining('git ls-remote failed'));

    await tester.enterText(address, remote);
    await tap(tester, find.text('Check access'));
    await waitFor(tester, find.textContaining('The repository is empty'));
    expect(find.textContaining('TODO.txt: 1 here'), findsOneWidget);
    expect(Directory(p.join(home.path, 'todo', '.git')).existsSync(), isFalse);

    // It depends on the computer whether Git knows the author.
    final name = find.byKey(const ValueKey('author name'));
    if (name.evaluate().isNotEmpty) {
      await tester.enterText(name, 'Me');
      await tester.enterText(
        find.byKey(const ValueKey('author email')),
        'me@example.com',
      );
      await tester.pump();
    }
    await tap(tester, find.text('Connect'));
    await waitFor(tester, find.text('Connected'));
    expect(git(['show', 'main:TODO.txt']), 'Задача');
    expect(
      file('.config/tasukami/config.toml').readAsStringSync(),
      "todo_file = '~/todo/TODO.txt'\n\n[sync]\nproviders = ['git']\n",
    );

    file('todo/TODO.txt').writeAsStringSync('Задача\nЕщё одна\n');
    await tap(tester, find.widgetWithText(ListTile, 'Synchronize'));
    await waitFor(tester, find.text('Synchronized'));
    expect(git(['show', 'main:TODO.txt']), 'Задача\nЕщё одна');
    expect(find.text('Ещё одна'), findsOneWidget);

    // The page is under the side menu.
    ProviderScope.containerOf(tester.element(find.byType(TasukamiApp)))
        .read(homeTabProvider.notifier)
        .open(HomeTab.settings);
    await tester.pump(const Duration(seconds: 1));
    Navigator.of(tester.element(find.byType(SettingsPage))).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            const Scaffold(body: SingleChildScrollView(child: LastCommits())),
      ),
    );
    await waitFor(tester, find.text('Last commits'));
    expect(find.text('chore(tasukami): Sync update'), findsOneWidget);
    expect(find.textContaining('Today, '), findsNWidgets(2));
  }, skip: Platform.isWindows);

  testWidgets('disconnects a wrong repository', (tester) async {
    final directory = p.join(home.path, 'todo');
    void inTodo(List<String> arguments) {
      final result = Process.runSync('git', ['-C', directory, ...arguments]);
      if (result.exitCode != 0) fail('git $arguments: ${result.stderr}');
    }

    // The connection has not been finished, so there is no upstream.
    inTodo(['init', '--quiet', '-b', 'main']);
    inTodo(['remote', 'add', 'origin', p.join(home.path, 'wrong.git')]);
    final repository = Directory(p.join(directory, '.git'));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          environmentProvider.overrideWith((ref) => {'HOME': home.path}),
          isPrivateDirectoryProvider.overrideWithValue(true),
        ],
        child: const TasukamiApp(),
      ),
    );
    await openMenu(tester);
    await tap(tester, find.widgetWithText(ListTile, 'Synchronize'));
    final address = find.byKey(const ValueKey('address'));
    await waitFor(tester, address);
    expect(tester.widget<TextField>(address).readOnly, isTrue);

    final button = find.widgetWithText(TextButton, 'Disconnect repository');
    await tap(tester, button);
    await tap(tester, find.text('Cancel'));
    await tester.pump(const Duration(seconds: 1));
    expect(repository.existsSync(), isTrue);

    // Tasks stay by default.
    await tap(tester, button);
    await waitFor(tester, find.byType(AlertDialog));
    expect(find.textContaining('They will be lost'), findsNothing);
    await tap(
      tester,
      find.descendant(of: find.byType(AlertDialog), matching: button),
    );
    await waitFor(tester, find.text('Disconnected'));
    expect(repository.existsSync(), isFalse);
    expect(file('todo/TODO.txt').readAsStringSync(), 'Задача\n');
    // Another address can be entered now.
    await waitFor(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.key == const ValueKey('address') &&
            !widget.readOnly,
      ),
    );
    expect(tester.widget<TextField>(address).controller!.text, isEmpty);
  }, skip: Platform.isWindows);
}
