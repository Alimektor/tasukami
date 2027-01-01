import 'package:tasukami/today_tasks.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Tasks that can be done today, and time for them.
class DayPlan {
  final List<TaskEntry> overdue;
  final List<TaskEntry> today;

  /// Tasks without a due date that can be started already.
  final List<TaskEntry> undated;

  /// Tasks that will be moved to today.
  final Set<TaskEntry> chosen;

  /// Time of tasks due today and [chosen] ones.
  final Duration load;

  const DayPlan._({
    required this.overdue,
    required this.today,
    required this.undated,
    required this.chosen,
    required this.load,
  });

  /// Overdue tasks are chosen from the start and the ones without a date are
  /// not, except for [changed] ones.
  factory DayPlan.of(
    Iterable<TaskEntry> entries, {
    Set<TaskEntry> changed = const {},
    required Duration estimate,
    DateTime? now,
  }) {
    final day = TaskDate(now ?? DateTime.now());
    final overdue = entries
        .dueBeforeToday(now: now)
        .sortedByPriority()
        .sortedByDue();
    final today = entries.pending
        .where((entry) => entry.task.due?.date == day)
        .sortedByPriority()
        .sortedByDue();
    final undated = entries.pending.where((entry) {
      final start = entry.task.start?.date;
      return entry.task.due == null &&
          (start == null || day.daysUntil(start) <= 0);
    }).sortedByPriority();
    final chosen = {
      ...overdue.where((entry) => !changed.contains(entry)),
      ...undated.where(changed.contains),
    };
    return DayPlan._(
      overdue: overdue,
      today: today,
      undated: undated,
      chosen: chosen,
      load: [...today, ...chosen].time(estimate),
    );
  }

  bool get isEmpty => overdue.isEmpty && today.isEmpty && undated.isEmpty;
}
