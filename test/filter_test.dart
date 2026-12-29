import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/side_menu.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  final filterField = find.byKey(const ValueKey('filter'));
  late MemoryTaskStore config;

  Future<void> open(WidgetTester tester, {String? saved}) async {
    config = MemoryTaskStore(saved);
    await openApp(
      tester,
      tasks: 'Buy milk @shop\nRead @home\nx Buy eggs @shop\n',
      config: config,
    );
  }

  void expectTasks(List<String> expected) {
    for (final task in ['Buy milk', 'Read', 'Buy eggs']) {
      expect(
        find.text(task),
        expected.contains(task) ? findsOneWidget : findsNothing,
        reason: task,
      );
    }
  }

  Future<void> type(WidgetTester tester, String query) async {
    await tester.enterText(filterField, query);
    await tester.pumpAndSettle();
  }

  testWidgets('shows how many tasks are found', (tester) async {
    await open(tester, saved: "[filters]\nerrands = '@shop'\n");
    expect(find.text('1 of 3 done'), findsOneWidget);
    for (final (query, text) in [
      ('@shop', '1 task found'),
      ('@shop & all', '2 tasks found'),
      ('@nowhere', 'No tasks found'),
      ('sort by priority', '1 of 3 done'),
      ('', '1 of 3 done'),
    ]) {
      await type(tester, query);
      expect(find.text(text), findsOneWidget, reason: query);
    }

    // The chosen filter and the typed text are counted together.
    await tester.tap(find.byTooltip('Open filters'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(SideMenu),
        matching: find.text('errands'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 task found'), findsOneWidget);
    await type(tester, 'read');
    expect(find.text('No tasks found'), findsOneWidget);
  });

  testWidgets('filters tasks while typing', (tester) async {
    await open(tester);
    expectTasks(['Buy milk', 'Read']);
    await type(tester, 'buy');
    expectTasks(['Buy milk']);
    await type(tester, 'buy & done');
    expectTasks(['Buy eggs']);

    // The previous filter is used until the new one is complete.
    await type(tester, 'buy & done |');
    expectTasks(['Buy eggs']);
    expect(find.text('Expected a condition'), findsOneWidget);
    await type(tester, 'buy & done | @home');
    expectTasks(['Buy eggs', 'Read']);

    await type(tester, '@nowhere');
    expect(find.text('No matching tasks'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear filter'));
    await tester.pumpAndSettle();
    expectTasks(['Buy milk', 'Read']);
  });

  String typed(WidgetTester tester) =>
      tester.widget<TextField>(filterField).controller!.text;

  testWidgets('uses the order of the filter', (tester) async {
    await openApp(tester, tasks: 'B @x\n(A) C @x\nA\nLater t:9999-01-01\n');
    List<String> shown() => [
      for (final section in containerOf(tester).read(sectionsProvider))
        for (final entry in section.entries) entry.task.content.value,
    ];
    TaskSorting setting() =>
        containerOf(tester).read(settingsProvider).of(AppSettings.sorting);
    Future<void> choose(String name) async {
      await tester.tap(find.byTooltip('Sort'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    expect(shown(), ['C', 'B', 'A']);
    await type(tester, '@x sort by file');
    expect(shown(), ['B', 'C']);

    await choose('Priority');
    expect(shown(), ['C', 'B']);
    expect(typed(tester), '@x sort by priority');
    expect(setting(), TaskSorting.due);

    await type(tester, 'sort by text');
    expect(shown(), ['A', 'B', 'C'], reason: 'future tasks are still hidden');
    await type(tester, '@x');
    await choose('File Order');
    expect(typed(tester), '@x', reason: 'the text has no order');
    expect(setting(), TaskSorting.file);
  });

  testWidgets('saves a filter', (tester) async {
    await open(tester);
    await type(tester, '@shop');
    await tester.tap(find.byTooltip('Save filter'));
    await tester.pumpAndSettle();

    final name = find.byType(TextFormField);
    await tester.enterText(name, ' ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('must be one non-empty line'), findsOneWidget);
    expect(config.text, isNull);

    await tester.enterText(name, 'Shop');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(config.text, "[filters]\nShop = '@shop'\n");
  });

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Open filters'));
    await tester.pumpAndSettle();
  }

  /// Finds a row of the side menu.
  Finder row(String text) => find.descendant(
    of: find.byType(SideMenu),
    matching: find.widgetWithText(ListTile, text),
  );

  Future<void> choose(WidgetTester tester, Finder finder, String action) async {
    await tester.longPress(finder);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, action));
    await tester.pumpAndSettle();
  }

  testWidgets('uses, renames, deletes and restores a saved filter', (
    tester,
  ) async {
    await open(tester, saved: "[filters]\nShop = '@shop'\n");
    await openMenu(tester);
    await tester.tap(row('Shop'));
    await tester.pumpAndSettle();
    expectTasks(['Buy milk']);

    await openMenu(tester);
    await choose(tester, row('Shop'), 'Rename');
    await tester.enterText(find.byType(TextFormField), 'Market');
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();
    expect(config.text, "[filters]\nMarket = '@shop'\n");

    await choose(tester, row('Market'), 'Delete');
    expect(row('Market'), findsNothing);
    expect(config.text, '[filters]\n');
    await tester.tap(row('All tasks'));
    await tester.pumpAndSettle();
    expectTasks(['Buy milk', 'Read']);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(config.text, "[filters]\nMarket = '@shop'\n");
  });

  testWidgets('searches in the chosen filter', (tester) async {
    config = MemoryTaskStore(
      "[filters]\nLate = 'overdue | (A) sort by text'\nBad = 'a &'\n",
    );
    await openApp(
      tester,
      tasks: 'B @x due:2020-01-01\n(A) C @x\n(A) A\nD @x\n',
      config: config,
    );
    List<String> shown() => [
      for (final section in containerOf(tester).read(sectionsProvider))
        for (final entry in section.entries) entry.task.content.value,
    ];
    final chip = find.widgetWithText(FilterChip, 'Late');

    await openMenu(tester);
    await tester.tap(row('Late'));
    await tester.pumpAndSettle();
    expect(typed(tester), isEmpty);
    expect(chip, findsOneWidget);
    expect(shown(), ['A', 'B', 'C']);
    await type(tester, '@x');
    expect(shown(), ['B', 'C']);
    await type(tester, '@x | A');
    expect(shown(), ['A', 'B', 'C'], reason: 'both have "|"');

    // The order of the saved filter is replaced in the search field.
    await type(tester, '@x');
    await tester.tap(find.byTooltip('Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Priority'));
    await tester.pumpAndSettle();
    expect(typed(tester), '@x sort by priority');
    expect(shown(), ['C', 'B']);

    await tester.tap(find.byTooltip('Save filter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Both');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      config.text,
      contains("Both = '(overdue | (A)) & @x sort by priority'"),
    );
    expect(typed(tester), isEmpty);
    expect(find.widgetWithText(FilterChip, 'Both'), findsOneWidget);
    expect(shown(), ['C', 'B']);

    // A chosen filter is replaced, but the search stays.
    await type(tester, '@x');
    await openMenu(tester);
    await tester.tap(row('Late'));
    await tester.pumpAndSettle();
    expect(typed(tester), '@x');
    expect(shown(), ['B', 'C']);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(chip, findsNothing);
    expect(shown(), ['B', 'C', 'D']);

    await openMenu(tester);
    await choose(tester, row('Late'), 'Edit in Smart Filter');
    expect(typed(tester), 'overdue | (A) sort by text');
    expect(chip, findsNothing);

    await type(tester, '');
    await openMenu(tester);
    await tester.tap(row('Bad'));
    await tester.pumpAndSettle();
    expect(find.text('Bad: Expected a condition'), findsOneWidget);
  });

  testWidgets('shows projects and contexts with numbers', (tester) async {
    final store = await openApp(
      tester,
      tasks: 'A +b @x\nB +b +a\nC +c +c\nx D +done\n',
    );
    await openMenu(tester);
    expect(row('done'), findsNothing);
    expect(
      find.descendant(of: row('b'), matching: find.text('2')),
      findsOneWidget,
    );
    double top(String text) => tester.getTopLeft(row(text)).dy;
    expect(top('a'), lessThan(top('b')));
    await changeSetting(tester, AppSettings.tagOrder, TagOrder.mostTasks);
    expect(top('b'), lessThan(top('a')));
    await changeSetting(tester, AppSettings.showTagCounts, false);
    expect(find.text('2'), findsNothing);

    await tester.tap(row('b'));
    await tester.pumpAndSettle();
    expect(find.text('C'), findsNothing);
    await openMenu(tester);
    await choose(tester, row('b'), 'Rename');
    final name = find.byType(TextFormField);
    await tester.enterText(name, 'two words');
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();
    expect(find.text('A name must be one word'), findsOneWidget);
    await tester.enterText(name, 'a');
    await tester.pumpAndSettle();
    expect(find.textContaining('will be joined'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();
    expect(store.text, 'A +a @x\nB +a\nC +c +c\nx D +done\n');
    expect(find.widgetWithText(FilterChip, 'a'), findsOneWidget);
    expect(find.text('C'), findsNothing);
  });

  testWidgets('reads filters again', (tester) async {
    await open(tester);
    config.text = "[filters]\nHome = '@home'\n";
    await tester.fling(find.text('Read'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    await openMenu(tester);
    expect(row('Home'), findsOneWidget);
  });

  testWidgets('pins filters and projects', (tester) async {
    await open(tester, saved: "[filters]\nShop = '@shop'\n");
    await openMenu(tester);
    await choose(tester, row('Shop'), 'Pin above the list');
    await choose(tester, row('home'), 'Pin above the list');
    await choose(tester, row('Shop'), 'Rename');
    await tester.enterText(find.byType(TextFormField), 'Market');
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(410, 450));
    await tester.pumpAndSettle();

    final pin = find.widgetWithText(FilterChip, 'Market');
    expect(find.widgetWithText(FilterChip, 'home'), findsOneWidget);
    await tester.tap(pin);
    await tester.pumpAndSettle();
    expectTasks(['Buy milk']);
    await tester.tap(pin);
    await tester.pumpAndSettle();
    expectTasks(['Buy milk', 'Read']);

    await tester.longPress(pin);
    await tester.pumpAndSettle();
    expect(pin, findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(pin, findsOneWidget);
  });

  testWidgets('shows a day by hours', (tester) async {
    await openApp(
      tester,
      tasks: 'Lunch time:13:00\nCall time:9:30\nMail time:09:00\nRead\n',
    );
    await type(tester, 'sort by time');
    final titles = [
      '9:00 AM · 2',
      '1:00 PM · 1',
      'No time · 1',
    ].map((title) => tester.getTopLeft(find.text(title)).dy).toList();
    expect(titles, [...titles]..sort());
    expect(
      tester.getTopLeft(find.text('Mail')).dy,
      lessThan(tester.getTopLeft(find.text('Call')).dy),
    );
  });

  testWidgets('saves new filters for all devices', (tester) async {
    config = MemoryTaskStore("[filters]\nMine = '@home'\n");
    final shared = MemoryTaskStore("[filters]\nerrands = '@shop'\n");
    await openApp(
      tester,
      tasks: 'Read @home\n',
      config: config,
      shared: shared,
    );
    final saved = containerOf(tester).read(savedFiltersProvider.notifier);
    expect(await saved.save('Now', 'today'), isNull);
    expect(await saved.rename((name: 'Mine', query: '@home'), 'Own'), isNull);
    expect(shared.text, "[filters]\nerrands = '@shop'\nNow = 'today'\n");
    expect(config.text, "[filters]\nOwn = '@home'\n");
    await tester.tap(find.byTooltip('Open filters'));
    await tester.pumpAndSettle();
    for (final name in ['errands', 'Now', 'Own']) {
      expect(find.text(name), findsWidgets, reason: name);
    }
  });
}
