import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/archive_provider.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami/repetitions.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// The first day of the week in the country that is chosen in the system.
final firstWeekdayProvider = Provider<int>(
  (ref) => firstWeekdayOf(PlatformDispatcher.instance.locale.countryCode),
);

/// The day whose schedule is shown.
final calendarDayProvider = NotifierProvider<CalendarDayNotifier, TaskDate>(
  CalendarDayNotifier.new,
);

class CalendarDayNotifier extends Notifier<TaskDate> {
  @override
  TaskDate build() => TaskDate(DateTime.now());

  void choose(TaskDate day) => state = day;

  /// Goes to the period after [period], or to the previous one if [step] is
  /// negative.
  void move(int step, {required Period period}) {
    if (period.kind != PeriodKind.month) {
      state = state.addDays(step * period.length);
      return;
    }
    final day = period.dayOf(step).value;
    final last = DateTime(day.year, day.month + 1, 0).day;
    final wanted = state.value.day;
    state = TaskDate(
      DateTime(day.year, day.month, wanted > last ? last : wanted),
    );
  }
}

final calendarPeriodProvider = Provider<Period>(
  (ref) => Period.of(
    ref.watchSetting(AppSettings.calendarPeriod),
    ref.watch(calendarDayProvider),
    firstWeekday: ref.watch(firstWeekdayProvider),
  ),
);

/// Tasks of one day. [repetitions] do not exist yet, their entries are tasks
/// that will repeat.
typedef DaySchedule = ({
  List<TaskEntry> due,
  List<TaskEntry> repetitions,
  List<TaskEntry> starts,
});

/// What is planned for [day]. Completed tasks are the last ones.
DaySchedule scheduleOf(
  Iterable<TaskEntry> entries,
  TaskDate day, {
  bool hasRepetitions = true,
  bool hasStarts = false,
  bool hasTimeFirst = true,
  DateTime? now,
}) {
  final due = entries.where((entry) => entry.task.due?.date == day);
  // The library puts tasks without time after the others.
  final sorted = due.pending.sortedByPriority().sortedByDue();
  final (timed, untimed) = (
    sorted.where((entry) => entry.task.time != null),
    sorted.where((entry) => entry.task.time == null),
  );
  return (
    due: [
      if (hasTimeFirst) ...timed,
      ...untimed,
      if (!hasTimeFirst) ...timed,
      ...due.completed,
    ],
    repetitions: [
      if (hasRepetitions)
        for (final entry in entries)
          if (entry.task
              .repetitions(
                from: day,
                to: day,
                kind: RepetitionKind.strict,
                now: now,
              )
              .isNotEmpty)
            entry,
    ],
    starts: [
      if (hasStarts)
        for (final entry in entries.pending)
          if (entry.task.start?.date == day && entry.task.due?.date != day)
            entry,
    ],
  );
}

final dayScheduleProvider = Provider<DaySchedule>(
  (ref) => scheduleOf(
    ref.watch(taskListProvider).value ?? const [],
    ref.watch(calendarDayProvider),
    hasRepetitions: ref.watchSetting(AppSettings.showRepetitions),
    hasStarts: ref.watchSetting(AppSettings.showStarts),
    hasTimeFirst:
        ref.watchSetting(AppSettings.untimedTasks) == UntimedTasks.last,
  ),
);

/// How many tasks due on the chosen day are done, also archived ones.
///
/// Future repetitions and tasks that only start on this day do not count.
final dayProgressProvider = Provider.autoDispose<({int done, int count})>((
  ref,
) {
  final day = ref.watch(calendarDayProvider);
  int countOf(Iterable<TaskEntry> entries) =>
      entries.where((entry) => entry.task.due?.date == day).length;
  final entries = ref.watch(taskListProvider).value ?? const <TaskEntry>[];
  final archive = ref.watch(archiveProvider).value ?? const <TaskEntry>[];
  final done = countOf(entries.completed) + countOf(archive.completed);
  return (done: done, count: done + countOf(entries.pending));
});

/// Numbers of tasks left on days of the shown period.
typedef DayCount = ({int due, int repetitions});

final calendarCountsProvider = Provider<Map<TaskDate, DayCount>>((ref) {
  final period = ref.watch(calendarPeriodProvider);
  final hasRepetitions = ref.watchSetting(AppSettings.showRepetitions);
  final counts = <TaskDate, DayCount>{};
  void add(TaskDate day, {int due = 0, int repetitions = 0}) {
    final count = counts[day] ?? (due: 0, repetitions: 0);
    counts[day] = (
      due: count.due + due,
      repetitions: count.repetitions + repetitions,
    );
  }

  for (final entry
      in (ref.watch(taskListProvider).value ?? const <TaskEntry>[]).pending) {
    final due = entry.task.due?.date;
    if (due != null && period.contains(due)) add(due, due: 1);
    if (!hasRepetitions) continue;
    for (final date in entry.task.repetitions(
      from: period.start,
      to: period.end,
      kind: RepetitionKind.strict,
    )) {
      add(date, repetitions: 1);
    }
  }
  return counts;
});
