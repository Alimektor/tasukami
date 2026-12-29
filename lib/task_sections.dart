import 'package:tasukami_core/tasukami_core.dart';

/// A titled part of the list.
typedef TaskSection = ({String title, List<TaskEntry> entries});

abstract final class TaskSections {
  static const done = 'Done';
}

/// Splits [entries] by due date. Empty sections are skipped.
List<TaskSection> sectionsOf(Iterable<TaskEntry> entries, {DateTime? now}) {
  final moment = now ?? DateTime.now();
  final today = TaskDate(moment);
  final overdue = entries.overdue(now: moment).toSet();
  final pending = entries.pending
      .where((entry) => !overdue.contains(entry))
      .toList()
      .sortedByPriority()
      .sortedByDue();

  List<TaskEntry> where(bool Function(TaskDate? due) test) => [
    for (final entry in pending)
      if (test(entry.task.due?.date)) entry,
  ];

  return [
    (title: 'Overdue', entries: overdue.sortedByPriority().sortedByDue()),
    (title: 'Today', entries: where((due) => due == today)),
    (title: 'Upcoming', entries: where((due) => due != null && due != today)),
    (title: 'Anytime', entries: where((due) => due == null)),
    (
      title: TaskSections.done,
      entries: entries.completed.sortedByCompletionDate(ascending: false),
    ),
  ].where((section) => section.entries.isNotEmpty).toList();
}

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
}
