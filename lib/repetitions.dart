import 'package:tasukami_core/tasukami_core.dart';

/// Which tasks with "rec:" have future repetitions.
enum RepetitionKind {
  /// Also ordinary ones ("rec:1w"). Their dates depend on the day of completion,
  /// so they are approximate: as if every task is completed on its due date.
  all,

  /// Only those whose dates are known: "rec:+1w".
  strict,
  none,
}

extension Repetitions on TaskItem {
  /// Due dates of the next repetitions from [from] to [to], both included.
  ///
  /// There are none in the past, and none for the task itself. A task that is
  /// overdue is expected to be completed today.
  Iterable<TaskDate> repetitions({
    required TaskDate from,
    required TaskDate to,
    RepetitionKind kind = RepetitionKind.all,
    DateTime? now,
  }) sync* {
    final rec = this.rec;
    final due = this.due?.date;
    if (rec == null || due == null) return;
    if (completion == Completion.completed) return;
    if (kind == RepetitionKind.none) return;
    if (kind == RepetitionKind.strict && !rec.isStrict) return;

    final today = TaskDate(now ?? DateTime.now());
    final isOverdue = due.daysUntil(today) > 0;
    final first = from.daysUntil(today) > 0 ? today : from;
    var date = rec.next(completedOn: isOverdue ? today : due, due: due);
    while (date.daysUntil(to) >= 0) {
      if (first.daysUntil(date) >= 0) yield date;
      date = rec.next(completedOn: date, due: date);
    }
  }
}
