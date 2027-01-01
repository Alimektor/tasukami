import 'package:tasukami_core/tasukami_core.dart';

extension TodayTasks on Iterable<TaskEntry> {
  /// Whether the user has completed something planned today, and there is
  /// nothing left for today.
  bool isTodayDone({DateTime? now}) {
    final today = TaskDate(now ?? DateTime.now());
    final hasLeft = pending.any((entry) {
      final due = entry.task.due?.date;
      return due != null && today.daysUntil(due) <= 0;
    });
    return !hasLeft &&
        completed.any(
          (entry) =>
              entry.task.due != null && entry.task.completionDate == today,
        );
  }

  /// Tasks whose due date is before today.
  Iterable<TaskEntry> dueBeforeToday({DateTime? now}) {
    final today = TaskDate(now ?? DateTime.now());
    return pending.where((entry) {
      final due = entry.task.due?.date;
      return due != null && today.daysUntil(due) < 0;
    });
  }

  /// Whether overdue tasks and the ones due today need more time than [rate].
  /// Tasks without "est:" take [estimate].
  bool isTodayTooBusy({
    required Duration rate,
    required Duration estimate,
    DateTime? now,
  }) {
    final today = TaskDate(now ?? DateTime.now());
    return pending
            .where((entry) {
              final due = entry.task.due?.date;
              return due != null && today.daysUntil(due) <= 0;
            })
            .time(estimate) >
        rate;
  }

  /// Time for all tasks. The ones without "est:" take [estimate].
  Duration time(Duration estimate) => fold(
    Duration.zero,
    (sum, entry) => sum + (entry.task.est?.duration ?? estimate),
  );
}
