import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tasukami/reminders/notifications.dart';
import 'package:tasukami/reminders/reminder.dart';
import 'package:tasukami/reminders/reminder_actions.dart';
import 'package:tasukami/reminders/reminder_title.dart';
import 'package:tasukami/reminders/reminders_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami_core/tasukami_core.dart';

import 'support.dart';

class FakeNotifications implements Notifications {
  bool allowed = false;
  bool exact = true;
  int requests = 0;
  List<Reminder> planned = const [];

  @override
  bool needsOpenApp = false;

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> isExact() async => exact;

  @override
  Future<void> request() async {
    requests++;
    allowed = true;
  }

  @override
  Future<void> requestExact() async => exact = true;

  @override
  Future<void> openSettings() async => allowed = true;

  @override
  Future<void> schedule(List<Reminder> reminders) async => planned = reminders;
}

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  group('planReminders', () {
    final now = DateTime(2026, 1, 15, 12);
    List<TaskEntry> parse(List<String> lines) => [
      for (final line in lines) TaskEntry(line),
    ];

    test('has only future times of tasks that are left', () {
      final reminders = planReminders(
        parse([
          'Later due:2026-01-16 time:10:00',
          'Soon due:2026-01-15 time:12:30',
          'Passed due:2026-01-15 time:11:00',
          'x Done due:2026-01-16 time:10:00',
          'Whole day due:2026-01-16',
          'No date time:15:00',
        ]),
        now: now,
      );
      expect(
        [for (final e in reminders) (reminderTitle(e.line!), e.at)],
        [
          ('Soon', DateTime(2026, 1, 15, 12, 30)),
          ('Later', DateTime(2026, 1, 16, 10)),
        ],
      );
    });

    test('has snoozed tasks until they are completed', () {
      const line = 'Passed due:2026-01-15 time:11:00';
      final snoozed = {line: DateTime(2026, 1, 15, 13)};
      expect(
        planReminders(parse([line]), now: now, snoozed: snoozed).single.at,
        DateTime(2026, 1, 15, 13),
      );
      expect(
        planReminders(parse(['x $line']), now: now, snoozed: snoozed),
        isEmpty,
      );
    });

    test('has summaries of days with tasks', () {
      List<(int, DaySummary)> summaries(List<String> lines) => [
        for (final e in planReminders(
          parse(lines),
          now: now,
          summaryTime: const TimeOfDay(hour: 9, minute: 0),
        ))
          (e.at.day, e.summary!),
      ];
      expect(summaries(['A']), isEmpty);
      expect(summaries(['A due:2026-01-15', 'B due:2026-01-17']).take(3), [
        // It is noon already, so there is none today.
        (16, (today: 0, overdue: 1)),
        (17, (today: 1, overdue: 1)),
        (18, (today: 0, overdue: 2)),
      ]);
    });

    test('has a limit', () {
      final lines = [
        for (var day = 16; day < 30; day++)
          for (var hour = 10; hour < 20; hour++)
            'T due:2026-01-$day time:$hour:00',
      ];
      expect(planReminders(parse(lines), now: now), hasLength(50));
    });
  });

  test('performs actions of notifications', () async {
    const line = 'Water due:2026-01-15 time:11:00 rec:+1w';
    final store = MemoryTaskStore('$line\n');
    final service = await TaskService.open(store);
    const snoozed = SnoozeStore();
    await performReminderAction(ReminderAction.snooze, line, service, snoozed);
    expect((await snoozed.read()).keys, [line]);
    expect(store.text, '$line\n');
    await performReminderAction(ReminderAction.done, line, service, snoozed);
    expect(store.text, startsWith('x '));
    expect(store.text, contains('due:2026-01-22'));
    final after = store.text;
    await performReminderAction(ReminderAction.done, line, service, snoozed);
    expect(store.text, after, reason: 'the task is already completed');
  });

  final tomorrow = TaskDate(DateTime.now()).addDays(1);

  testWidgets('asks once and plans notifications', (tester) async {
    final notifications = FakeNotifications();
    await openApp(tester, tasks: 'Read\n', notifications: notifications);
    Future<void> add(String line) async {
      await tester.tap(find.byTooltip('New task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('quick panel')), line);
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(200, 20));
      await tester.pumpAndSettle();
    }

    await add('Buy');
    expect(notifications.requests, 0);
    await add('Call due:$tomorrow time:10:00');
    expect(notifications.requests, 1);
    await tester.pump(RemindersNotifier.delay);
    await tester.pumpAndSettle();
    expect(notifications.planned.single.line, contains('Call'));

    await changeSetting(tester, AppSettings.tasksWithTime, false);
    await tester.pump(RemindersNotifier.delay);
    await tester.pumpAndSettle();
    expect(notifications.planned, isEmpty);
    await changeSetting(tester, AppSettings.morningSummary, true);
    await tester.pump(RemindersNotifier.delay);
    await tester.pumpAndSettle();
    expect(notifications.planned.first.summary, isNotNull);
  });

  testWidgets('opens and completes a task', (tester) async {
    final line = 'Call due:$tomorrow time:10:00';
    final store = await openApp(tester, tasks: '$line\n');
    final actions = containerOf(tester).read(reminderActionsProvider);
    await actions.perform(ReminderAction.open, line);
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);
    Navigator.pop(tester.element(find.text('Edit task')));
    await tester.pumpAndSettle();
    await actions.perform(ReminderAction.done, line);
    await tester.pumpAndSettle();
    expect(store.text, startsWith('x '));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('explains the permission in the settings', (tester) async {
    final notifications = FakeNotifications()..exact = false;
    await openApp(tester, tasks: 'Read\n', notifications: notifications);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(find.textContaining('turned off in the system'), findsOneWidget);
    await tester.tap(find.text('Open system settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('a few minutes late'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications are allowed'), findsOneWidget);

    expect(find.text('9:00 AM'), findsOneWidget);
    final time = AppSettings.summaryTime;
    expect(time.decode('7:05'), const TimeOfDay(hour: 7, minute: 5));
    expect(time.encode(const TimeOfDay(hour: 7, minute: 5)), '7:05');
    for (final wrong in ['', '24:00', '7', 'a:b', '7:60']) {
      expect(time.decode(wrong), isNull, reason: wrong);
    }
  });
}
