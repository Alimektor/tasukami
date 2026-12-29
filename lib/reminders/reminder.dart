import 'package:material_ui/material_ui.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Numbers for the morning summary.
typedef DaySummary = ({int today, int overdue});

/// A notification to show at the time [at]. It is about a task, or it is a
/// [summary] of the day.
typedef Reminder = ({DateTime at, String? line, DaySummary? summary});

/// Lines of tasks that have to be reminded again, with the time.
typedef Snoozed = Map<String, DateTime>;

/// Systems keep a limited number of notifications: iOS has 64.
const _maxReminders = 50;

/// How many days ahead there are summaries if the application is not opened.
const _summaryDays = 7;

/// Returns future notifications, the nearest ones first.
List<Reminder> planReminders(
  Iterable<TaskEntry> entries, {
  required DateTime now,
  bool hasTasks = true,
  TimeOfDay? summaryTime,
  Snoozed snoozed = const {},
}) {
  final pending = entries.pending.toList();
  final reminders = <Reminder>{
    if (hasTasks)
      for (final TaskEntry(:task, :line) in pending) ...[
        if ((task.due?.date, task.time) case (final date?, final time?))
          (at: _at(date, time.hour, time.minute), line: line, summary: null),
        if (snoozed[line] case final at?) (at: at, line: line, summary: null),
      ],
    if (summaryTime != null) ..._summaries(pending, summaryTime, now),
  }.where((reminder) => reminder.at.isAfter(now)).toList();
  reminders.sort((a, b) => a.at.compareTo(b.at));
  return reminders.take(_maxReminders).toList();
}

DateTime _at(TaskDate date, int hour, int minute) {
  final DateTime(:year, :month, :day) = date.value;
  return DateTime(year, month, day, hour, minute);
}

/// Without changes, tasks that are not completed become overdue the next day.
Iterable<Reminder> _summaries(
  List<TaskEntry> pending,
  TimeOfDay time,
  DateTime now,
) sync* {
  for (var i = 0; i < _summaryDays; i++) {
    final date = TaskDate(now).addDays(i);
    var (today, overdue) = (0, 0);
    for (final entry in pending) {
      final due = entry.task.due?.date;
      if (due == null) continue;
      final left = date.daysUntil(due);
      if (left == 0) today++;
      if (left < 0) overdue++;
    }
    if (today + overdue == 0) continue;
    yield (
      at: _at(date, time.hour, time.minute),
      line: null,
      summary: (today: today, overdue: overdue),
    );
  }
}
