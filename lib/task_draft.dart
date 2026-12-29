import 'package:tasukami_core/tasukami_core.dart';

/// Parts of a task that are edited separately: words with tags, a priority
/// and a due date.
typedef TaskDraft = ({String text, Priority priority, TaskDate? due});

TaskDraft draftOf(TaskItem task) {
  final body = task.uncomplete().copyWith(
    priority: Priority.noPriority,
    fields: [
      for (final field in task.fields)
        if (field.key != 'due') field,
    ],
  );
  final created = task.creationDate;
  final line = '$body';
  return (
    text: created == null ? line : line.substring('$created'.length).trim(),
    priority: task.priority,
    due: task.due?.date,
  );
}

/// Returns [task] with changes from [draft].
///
/// A priority or a due date typed in the text is used if none is selected.
TaskItem applyDraft(TaskItem task, TaskDraft draft) {
  final result = TaskItem.parse(draft.text).copyWith(
    completion: task.completion,
    completionDate: task.completionDate,
    creationDate: task.creationDate,
    priority: draft.priority == Priority.noPriority ? null : draft.priority,
  );
  final due = draft.due;
  return due == null ? result : result.withDue(due);
}
