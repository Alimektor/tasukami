import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/task_choices.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Quick changes of a task, opened with a right click. Any choice is saved at once.
class TaskMenu extends StatelessWidget {
  final TaskItem task;
  final void Function(TaskItem task) onChanged;
  final VoidCallback onSelect;
  final VoidCallback onDelete;

  const TaskMenu({
    super.key,
    required this.task,
    required this.onChanged,
    required this.onSelect,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    void close(VoidCallback action) {
      Navigator.pop(context);
      action();
    }

    void change(TaskItem Function(TaskItem task) change) =>
        close(() => onChanged(change(task)));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(
              task.content.value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(texts.dueDate, style: theme.textTheme.labelLarge),
            DateChoices(task: task, onChange: change),
            const SizedBox(height: 8),
            Text(texts.priority, style: theme.textTheme.labelLarge),
            PriorityChoices(task: task, onChange: change),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check_box_outlined),
              title: Text(texts.gestureSelect),
              onTap: () => close(onSelect),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              iconColor: theme.colorScheme.error,
              textColor: theme.colorScheme.error,
              leading: const Icon(Icons.delete_outline),
              title: Text(texts.delete),
              onTap: () => close(onDelete),
            ),
          ],
        ),
      ),
    );
  }
}
