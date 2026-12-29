import 'package:tasukami/period.dart';
import 'package:tasukami/repetitions.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Which days are compared with the task rate.
enum CountDays { fromToday, wholePeriod }

/// Which tasks are part of the workload.
enum WorkloadTasks { due, completed, everything }

typedef StatsOptions = ({
  /// Time for tasks in one day.
  Duration rate,

  /// Time of a task without "est:".
  Duration estimate,
  CountDays days,
  RepetitionKind repetitions,
  WorkloadTasks tasks,
});

/// Time of tasks and time for them in a day or a month.
typedef Load = ({Period period, Duration load, Duration rate});

extension LoadExcess on Load {
  /// Time that does not fit. A load equal to the rate fits.
  Duration get excess => load > rate ? load - rate : Duration.zero;
}

/// Tasks of a period in numbers.
class Stats {
  final Period period;

  /// Tasks completed in the period, also archived ones.
  final int done;

  /// Tasks that are due in the period, and overdue ones if it is the current
  /// period.
  final int left;

  /// Days, or months of a year.
  ///
  /// In a period that has passed this is the time of completed tasks.
  final List<Load> bars;

  /// Days that do not fit.
  final List<Load> overloaded;

  /// The whole workload that is compared with the rate.
  final Load total;

  /// Tasks without a due date.
  final ({int count, Duration load}) undated;

  /// Tasks of the workload without "est:".
  final int withoutEstimate;

  /// Whether some dates are approximate, see [RepetitionKind.all].
  final bool hasApproximate;
  final bool isPast;
  final bool isCurrent;

  const Stats._({
    required this.period,
    required this.done,
    required this.left,
    required this.bars,
    required this.overloaded,
    required this.total,
    required this.undated,
    required this.withoutEstimate,
    required this.hasApproximate,
    required this.isPast,
    required this.isCurrent,
  });

  /// Whether everything fits into the rate. Days are not taken into account.
  bool get fits => total.excess == Duration.zero;

  bool get isEmpty =>
      done == 0 &&
      left == 0 &&
      undated.count == 0 &&
      bars.every((bar) => bar.load == Duration.zero);

  factory Stats.of(
    Period period, {
    required Iterable<TaskEntry> entries,
    Iterable<TaskEntry> archive = const [],
    required StatsOptions options,
    DateTime? now,
  }) {
    final today = TaskDate(now ?? DateTime.now());
    final isCurrent = period.contains(today);
    final isPast = period.end.daysUntil(today) > 0;
    final loads = <TaskDate, Duration>{};
    final unestimated = <TaskEntry>{};
    var hasApproximate = false;
    Duration add(TaskDate? day, TaskEntry entry) {
      final est = entry.task.est?.duration;
      if (est == null) unestimated.add(entry);
      final time = est ?? options.estimate;
      if (day != null) loads[day] = (loads[day] ?? Duration.zero) + time;
      return time;
    }

    final completed = [
      for (final entry in [...entries.completed, ...archive.completed])
        if (entry.task.completionDate case final day? when period.contains(day))
          (day: day, entry: entry),
    ];
    if (isPast || options.tasks == WorkloadTasks.completed) {
      for (final (:day, :entry) in completed) {
        add(day, entry);
      }
    }

    var left = 0;
    var undatedCount = 0;
    var undatedLoad = Duration.zero;
    for (final entry in entries.pending) {
      final task = entry.task;
      final due = task.due?.date;
      if (due == null) {
        undatedCount++;
        undatedLoad += task.est?.duration ?? options.estimate;
        continue;
      }
      final isOverdue = due.daysUntil(today) > 0;
      if (period.contains(due) || (isCurrent && isOverdue)) left++;
      if (isPast) continue;
      if (isOverdue) {
        if (isCurrent) add(today, entry);
      } else if (period.contains(due)) {
        add(due, entry);
      }
      for (final date in task.repetitions(
        from: period.start,
        to: period.end,
        kind: options.repetitions,
        now: now,
      )) {
        add(date, entry);
        if (!task.rec!.isStrict) hasApproximate = true;
      }
    }

    // Days before today have no rate, so they can not be too busy.
    final counted = options.days == CountDays.fromToday && isCurrent
        ? today
        : period.start;
    Load loadOf(Period part) {
      var (load, days) = (Duration.zero, 0);
      for (final day in part.days) {
        load += loads[day] ?? Duration.zero;
        if (counted.daysUntil(day) >= 0) days++;
      }
      return (period: part, load: load, rate: options.rate * days);
    }

    final days = [
      for (final day in period.days) loadOf(Period.of(PeriodKind.day, day)),
    ];
    final countedDays = days.where(
      (day) => counted.daysUntil(day.period.start) >= 0,
    );
    final undated = options.tasks == WorkloadTasks.everything && !isPast;
    if (undated) {
      unestimated.addAll(
        entries.pending.where(
          (entry) => entry.task.due == null && entry.task.est == null,
        ),
      );
    }
    return Stats._(
      period: period,
      done: completed.length,
      left: left,
      bars: period.kind != PeriodKind.year
          ? days
          : [
              for (var month = 1; month <= 12; month++)
                loadOf(
                  Period.of(
                    PeriodKind.month,
                    TaskDate(DateTime(period.start.value.year, month)),
                  ),
                ),
            ],
      overloaded: isPast
          ? const []
          : [
              for (final day in countedDays)
                if (day.excess > Duration.zero) day,
            ],
      total: (
        period: period,
        load: countedDays.fold(
          undated ? undatedLoad : Duration.zero,
          (sum, day) => sum + day.load,
        ),
        rate: options.rate * countedDays.length,
      ),
      undated: (count: undatedCount, load: undatedLoad),
      withoutEstimate: unestimated.length,
      hasApproximate: hasApproximate,
      isPast: isPast,
      isCurrent: isCurrent,
    );
  }
}
