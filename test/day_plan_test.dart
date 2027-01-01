import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/day_plan_page.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  final today = TaskDate(DateTime.now());
  final tomorrow = today.addDays(1);
  final shared = "[stats]\nrate = '4:00'\nestimate = '0:30'\n";

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<MemoryTaskStore> open(WidgetTester tester, String tasks) async {
    final store = await openApp(
      tester,
      tasks: tasks,
      shared: MemoryTaskStore(shared),
    );
    await tap(tester, find.byIcon(Icons.menu));
    await tap(tester, find.text('Day Plan'));
    return store;
  }

  testWidgets('moves chosen tasks to today with one undo', (tester) async {
    final tasks =
        'Old due:2020-01-01 est:2h\nOlder due:2019-01-01 est:3h\n'
        'Now due:$today est:1h\nSome\nLater due:$tomorrow\n'
        'Hidden t:$tomorrow\nx Done\n';
    final store = await open(tester, tasks);
    expect(find.text('Later'), findsNothing);
    expect(find.text('Hidden'), findsNothing);
    expect(find.text('Planned 6 h of 4 h'), findsOneWidget);
    expect(find.text('2 h does not fit'), findsOneWidget);

    await tap(tester, find.widgetWithText(CheckboxListTile, 'Older'));
    await tap(tester, find.widgetWithText(CheckboxListTile, 'Some'));
    expect(find.text('Planned 3 h 30 min of 4 h'), findsOneWidget);
    expect(find.text('30 min left'), findsOneWidget);

    await tap(tester, find.text('Move 2 tasks to today'));
    expect(find.byType(DayPlanPage), findsNothing);
    expect(
      store.text,
      tasks
          .replaceFirst('due:2020-01-01', 'due:$today')
          .replaceFirst('Some', 'Some due:$today'),
    );
    await tap(tester, find.text('Undo'));
    expect(store.text, tasks);
  });

  testWidgets('chooses all overdue tasks or none', (tester) async {
    await open(tester, 'A due:2020-01-01\nB due:2020-01-01\n');
    final all = find.byWidgetPredicate(
      (widget) => widget is Checkbox && widget.tristate,
    );
    await tap(tester, all);
    expect(find.text('No tasks to move'), findsOneWidget);
    await tap(tester, find.widgetWithText(CheckboxListTile, 'A'));
    expect(tester.widget<Checkbox>(all).value, isNull);
    await tap(tester, all);
    expect(find.text('Move 2 tasks to today'), findsOneWidget);
  });

  testWidgets('opens from overdue tasks', (tester) async {
    await openApp(tester, tasks: 'A due:2020-01-01\n');
    await tap(tester, find.byTooltip('Day Plan'));
    expect(find.byType(DayPlanPage), findsOneWidget);
    expect(find.text('Planned 1 h of 16 h'), findsOneWidget);
  });

  testWidgets('has a message without tasks', (tester) async {
    await open(tester, 'Later due:$tomorrow\n');
    expect(find.text('Nothing to plan'), findsOneWidget);
  });

  testWidgets('makes the cat worried if today does not fit', (tester) async {
    CatMood mood() => tester.widget<Cat>(find.byType(Cat).first).mood;
    final busy = find.textContaining('too much for today');
    await openApp(
      tester,
      tasks: 'A due:$today est:4h\nB\nC due:$tomorrow\n',
      shared: MemoryTaskStore(shared),
    );
    expect(mood(), CatMood.awake, reason: 'exactly the rate fits');
    expect(busy, findsNothing);

    await openApp(
      tester,
      tasks: 'A due:$today est:4h\nB due:2020-01-01\n',
      shared: MemoryTaskStore(shared),
    );
    expect(mood(), CatMood.worried);
    expect(busy, findsOneWidget);
  });
}
