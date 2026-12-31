import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/calendar_provider.dart';
import 'package:tasukami/paw_checkbox.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/task_tile.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

void main() {
  TaskDate date(String text) => TaskDate.parse(text);

  group('Period', () {
    test('has the right days', () {
      for (final (kind, day, first, start, end) in [
        (PeriodKind.week, '2026-01-01', 1, '2025-12-29', '2026-01-04'),
        (PeriodKind.week, '2026-01-04', 7, '2026-01-04', '2026-01-10'),
        (PeriodKind.week, '2026-01-02', 6, '2025-12-27', '2026-01-02'),
        (PeriodKind.month, '2028-02-10', 1, '2028-02-01', '2028-02-29'),
        (PeriodKind.month, '2026-12-31', 1, '2026-12-01', '2026-12-31'),
        (PeriodKind.year, '2026-06-01', 1, '2026-01-01', '2026-12-31'),
      ]) {
        final period = Period.of(kind, date(day), firstWeekday: first);
        expect(('${period.start}', '${period.end}'), (start, end));
        expect(period.days.last, period.end);
      }
      expect(Period.of(PeriodKind.year, date('2028-01-01')).length, 366);
    });

    test('knows countries', () {
      expect(firstWeekdayOf('US'), DateTime.sunday);
      expect(firstWeekdayOf('EG'), DateTime.saturday);
      expect(firstWeekdayOf('RU'), DateTime.monday);
      expect(firstWeekdayOf(null), DateTime.monday);
    });
  });

  test('makes a schedule of a day', () {
    final entries = [
      for (final line in [
        'x Done due:2026-01-20',
        'Any due:2026-01-20',
        '(A) Important due:2026-01-20',
        'Late due:2026-01-20 time:18:00',
        'Early due:2026-01-20 time:09:00',
        'Strict due:2026-01-13 rec:+1w',
        'Habit due:2026-01-13 rec:1w',
        'Begin t:2026-01-20',
        'Other due:2026-01-21',
      ])
        TaskEntry(line),
    ];
    List<String> names(List<TaskEntry> entries) => [
      for (final entry in entries) entry.task.content.value,
    ];
    final now = DateTime(2026, 1, 12);
    final day = date('2026-01-20');
    var schedule = scheduleOf(entries, day, now: now);
    expect(names(schedule.due), ['Early', 'Late', 'Important', 'Any', 'Done']);
    expect(names(schedule.repetitions), ['Strict']);
    expect(schedule.starts, isEmpty);
    schedule = scheduleOf(
      entries,
      day,
      hasRepetitions: false,
      hasStarts: true,
      hasTimeFirst: false,
      now: now,
    );
    expect(names(schedule.due), ['Important', 'Any', 'Early', 'Late', 'Done']);
    expect(schedule.repetitions, isEmpty);
    expect(names(schedule.starts), ['Begin']);
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final today = TaskDate(DateTime.now());

  Future<MemoryTaskStore> openCalendar(WidgetTester tester) async {
    final store = await openApp(
      tester,
      tasks: 'Call due:$today time:10:00\nWater due:$today rec:+1w\nPlain\n',
    );
    await tap(tester, find.byIcon(Icons.calendar_month_outlined));
    return store;
  }

  TaskDate chosen(WidgetTester tester) =>
      containerOf(tester).read(calendarDayProvider);

  testWidgets('shows a day and future repetitions', (tester) async {
    await openCalendar(tester);
    expect(find.text('Call').hitTestable(), findsOneWidget);
    expect(find.text('Plain').hitTestable(), findsNothing);
    containerOf(tester)
        .read(calendarDayProvider.notifier)
        .choose(today.addDays(7));
    await tester.pumpAndSettle();
    expect(find.text('Call').hitTestable(), findsNothing);
    expect(find.byIcon(Icons.repeat).hitTestable(), findsOneWidget);
    await tap(tester, find.text('Water').hitTestable());
    expect(find.text('Edit task'), findsOneWidget);
  });

  testWidgets('shows how many tasks of a day are done', (tester) async {
    final tomorrow = today.addDays(1);
    await openApp(
      tester,
      tasks:
          'x $today Done due:$today\nCall due:$today\nWater due:$today rec:+1w\n'
          'Begin t:$today\nOther due:$tomorrow\nx $today Plain\n',
      archive: MemoryTaskStore(
        'x $today Archived due:$today\nx $today Old due:$tomorrow\n',
      ),
    );
    await tap(tester, find.byIcon(Icons.calendar_month_outlined));
    await changeSetting(tester, AppSettings.showStarts, true);
    expect(find.text('2 of 4 done').hitTestable(), findsOneWidget);
    final call = find.ancestor(
      of: find.text('Call').hitTestable(),
      matching: find.byType(TaskTile),
    );
    await tap(
      tester,
      find.descendant(of: call, matching: find.byType(PawCheckbox)),
    );
    expect(find.text('3 of 4 done').hitTestable(), findsOneWidget);

    final days = containerOf(tester).read(calendarDayProvider.notifier);
    days.choose(tomorrow);
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 done').hitTestable(), findsOneWidget);
    // Only a future repetition.
    days.choose(today.addDays(7));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.repeat).hitTestable(), findsOneWidget);
    expect(find.textContaining(' done').hitTestable(), findsNothing);
  });

  testWidgets('changes the period', (tester) async {
    await openCalendar(tester);
    await tap(tester, find.text('Week'));
    await tap(tester, find.byTooltip('Next'));
    expect(chosen(tester), today.addDays(7));
    await tap(tester, find.widgetWithText(TextButton, 'Today'));
    await tap(tester, find.text('Day'));
    await tap(tester, find.byTooltip('Previous'));
    expect(chosen(tester), today.addDays(-1));

    await tap(tester, find.text('Month'));
    final days = containerOf(tester).read(calendarDayProvider.notifier);
    days.choose(date('2026-01-31'));
    await tester.pumpAndSettle();
    await tester.fling(find.text('15'), const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(chosen(tester), date('2026-02-28'));
    await tap(tester, find.text('10'));
    expect(chosen(tester), date('2026-02-10'));

    await changeSetting(tester, AppSettings.pullPeriod, true);
    await tester.fling(find.text('10'), const Offset(0, -100), 1000);
    await tester.pumpAndSettle();
    expect(find.text('20'), findsNothing);
    await changeSetting(tester, AppSettings.periodSwitch, PeriodSwitch.menu);
    expect(find.text('Month'), findsNothing);
    await tap(tester, find.byTooltip('Period'));
    await tap(tester, find.text('Month'));
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('pasted tasks are for the chosen day', (tester) async {
    final store = await openCalendar(tester);
    final tomorrow = today.addDays(1);
    containerOf(tester).read(calendarDayProvider.notifier).choose(tomorrow);
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('New task'));
    await tester.enterText(
      find.byKey(const ValueKey('quick panel')),
      'Milk\nBread due:2099-01-01\nTea due:$tomorrow',
    );
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(FilledButton, 'Add 3'));
    expect(
      store.text,
      endsWith('Milk due:$tomorrow\nBread due:2099-01-01\nTea due:$tomorrow\n'),
    );
  });

  testWidgets('has the same functions as the list', (tester) async {
    final store = await openCalendar(tester);
    final tomorrow = today.addDays(1);
    containerOf(tester).read(calendarDayProvider.notifier).choose(tomorrow);
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('New task'));
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('quick panel')),
    );
    expect(field.controller!.selection.baseOffset, 0);
    field.controller!.text = 'New${field.controller!.text}';
    await tap(tester, find.widgetWithText(FilledButton, 'Add'));
    expect(store.text, contains('New due:$tomorrow'));
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('New').hitTestable());
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Delete').hitTestable());
    expect(store.text, isNot(contains('New')));
  });
}
