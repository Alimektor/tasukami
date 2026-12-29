import 'package:material_ui/material_ui.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows one task of the list.
class TaskTile extends StatelessWidget {
  final TaskEntry entry;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  const TaskTile({
    super.key,
    required this.entry,
    required this.onToggle,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final task = entry.task;
    final isCompleted = task.completion == Completion.completed;
    final isOverdue = [entry].overdue().isNotEmpty;
    final details = [
      if (task.priority != Priority.noPriority) task.priority,
      ...task.projects,
      ...task.contexts,
      ...task.fields,
    ].join(' ');

    return ListTile(
      leading: Checkbox(value: isCompleted, onChanged: (_) => onToggle()),
      title: Text(
        // A task can consist only of tags.
        task.content.value.isEmpty ? entry.line : task.content.value,
        style: isCompleted
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: details.isEmpty
          ? null
          : Text(
              details,
              style: isOverdue
                  ? TextStyle(color: Theme.of(context).colorScheme.error)
                  : null,
            ),
      onTap: onEdit,
    );
  }
}
