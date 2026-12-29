import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/paw_checkbox.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/app_theme.dart';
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final task = entry.task;
    final isCompleted = task.completion == Completion.completed;
    final isOverdue = [entry].overdue().isNotEmpty;
    final hasPriority = task.priority != Priority.noPriority;
    final color = PriorityColors.of(context).colorOf(task.priority);
    // A task can consist only of tags.
    final title = task.content.value.isEmpty ? entry.line : task.content.value;
    final due = task.due;
    final time = task.time;

    final details = [
      if (due != null)
        _Detail(
          icon: Icons.event,
          text: [dateLabel(context, due.date), ?time?.value].join(' '),
          color: isOverdue ? scheme.error : null,
        ),
      if (task.rec case final rec?)
        _Detail(icon: Icons.repeat, text: rec.value),
      for (final project in task.projects) _Detail(text: '$project'),
      for (final tag in task.contexts) _Detail(text: '$tag'),
      for (final field in task.fields)
        if (field != due && field != task.rec && (field != time || due == null))
          _Detail(text: '$field'),
    ];

    return Card(
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          child: Row(
            children: [
              PawCheckbox(
                value: isCompleted,
                onChanged: onToggle,
                color: hasPriority ? color : scheme.outline,
                label: Texts.of(context).doneLabel(title),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: isCompleted ? scheme.onSurfaceVariant : null,
                        decoration: isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (details.isNotEmpty)
                      Wrap(spacing: 8, runSpacing: 4, children: details),
                  ],
                ),
              ),
              if (hasPriority && !isCompleted) ...[
                const SizedBox(width: 8),
                Icon(Icons.flag, size: 16, color: color),
                const SizedBox(width: 4),
                Text(task.priority.code, style: theme.textTheme.labelLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color? color;

  const _Detail({this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = this.color ?? theme.colorScheme.onSurfaceVariant;
    return Text.rich(
      TextSpan(
        children: [
          if (icon != null)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(icon, size: 14, color: color),
              ),
            ),
          TextSpan(text: text),
        ],
      ),
      style: theme.textTheme.bodySmall?.copyWith(color: color),
    );
  }
}
