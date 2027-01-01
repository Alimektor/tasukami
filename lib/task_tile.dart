import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/chosen_task.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/duration_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/paw_checkbox.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_gestures.dart';
import 'package:tasukami/task_markdown.dart';
import 'package:tasukami/task_text.dart';
import 'package:tasukami/time_label.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows one task of the list.
class TaskTile extends ConsumerWidget {
  final TaskEntry entry;

  const TaskTile(this.entry, {super.key});

  /// Scrolls to the task if it was chosen with the keyboard.
  static void _show(BuildContext context) {
    if (!context.mounted) return;
    for (final policy in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      Scrollable.ensureVisible(context, alignmentPolicy: policy);
    }
  }

  void _onTap(WidgetRef ref) {
    final selection = ref.read(selectionProvider.notifier);
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isShiftPressed) {
      selection.extendTo(entry);
    } else if (keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        ref.read(selectionProvider) != null) {
      selection.toggle(entry);
    } else {
      ref.read(taskActionsProvider).openForm(entry);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final actions = ref.read(taskActionsProvider);
    // Is `null` if tasks are not being selected.
    final isSelected = ref.watch(
      selectionProvider.select((state) => state?.entries.contains(entry)),
    );
    bool isThis(TaskEntry? chosen) => chosen == entry;
    final isChosen = ref.watch(chosenTaskProvider.select(isThis));
    ref.listen(chosenTaskProvider.select(isThis), (_, isChosen) {
      if (isChosen) _show(context);
    });
    final task = entry.task;
    final isCompleted = task.completion == Completion.completed;
    final hasPriority = task.priority != Priority.noPriority;
    final color = PriorityColors.of(context).colorOf(task.priority);
    // A task can consist only of tags.
    final title = task.content.value.isEmpty ? entry.line : task.content.value;
    final name = withoutMarkdown(title);
    final isDetailed =
        ref.setting(AppSettings.taskLayout) == TaskLayout.detailed;
    final details = isDetailed
        ? _detailedRows(context, entry)
        : _compactDetails(context, entry);

    // It can be the only sign that the task starts later, so the date is shown
    // too.
    final isPale =
        ref.setting(AppSettings.futureTasks) == FutureTasks.pale &&
        !isCompleted &&
        [entry].started().isEmpty;
    return TaskGestures(
      entry: entry,
      child: Opacity(
        opacity: isPale ? 0.6 : 1,
        child: Card(
          color: isSelected ?? false ? scheme.secondaryContainer : null,
          shape: isChosen
              ? RoundedRectangleBorder(
                  borderRadius: cardRadius,
                  side: BorderSide(color: scheme.primary, width: 2),
                )
              : null,
          child: InkWell(
            onTap: () => _onTap(ref),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                crossAxisAlignment: isDetailed
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  isSelected == null
                      ? PawCheckbox(
                          value: isCompleted,
                          onChanged: () => actions.toggle(entry),
                          color: hasPriority ? color : scheme.outline,
                          label: Texts.of(context).doneLabel(name),
                        )
                      : IgnorePointer(
                          child: Checkbox(
                            value: isSelected,
                            onChanged: (_) {},
                            semanticLabel: name,
                          ),
                        ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        // Next to the checkbox, which is higher.
                        if (isDetailed) const SizedBox(height: 4),
                        TaskText(
                          title,
                          maxLines: switch (ref.setting(
                            AppSettings.textLines,
                          )) {
                            TextLines.three => 3,
                            TextLines.one => 1,
                            TextLines.all => null,
                          },
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isCompleted ? scheme.onSurfaceVariant : null,
                            decoration: isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (isDetailed)
                          ...details
                        else if (details.isNotEmpty)
                          Wrap(spacing: 8, runSpacing: 4, children: details),
                      ],
                    ),
                  ),
                  if (hasPriority && !isCompleted)
                    Padding(
                      padding: EdgeInsets.only(
                        left: 8,
                        top: isDetailed ? 8 : 0,
                      ),
                      child: Row(
                        spacing: 4,
                        children: [
                          Icon(Icons.flag, size: 16, color: color),
                          Text(
                            task.priority.code,
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fields that have their own places in layouts.
Iterable<TaskField> _otherFields(TaskItem task) => task.fields.where(
  (field) =>
      field != task.due &&
      field != task.start &&
      field != task.rec &&
      field != task.est &&
      field != task.time,
);

Color? _dueColor(BuildContext context, TaskEntry entry) =>
    [entry].overdue().isEmpty ? null : Theme.of(context).colorScheme.error;

/// Everything in one or two rows.
List<Widget> _compactDetails(BuildContext context, TaskEntry entry) {
  final task = entry.task;
  final time = task.time;
  return [
    if (task.due case final due?)
      TaskDetail(
        icon: Icons.event,
        text: [
          dateLabel(context, due.date),
          if (time != null) timeLabel(context, time),
        ].join(' '),
        color: _dueColor(context, entry),
      )
    else if (time != null)
      TaskDetail(icon: Icons.schedule, text: timeLabel(context, time)),
    if (task.rec case final rec?)
      TaskDetail(icon: Icons.repeat, text: rec.value),
    if (task.est case final est?)
      TaskDetail(
        icon: Icons.timer_outlined,
        text: durationLabel(Texts.of(context), est.duration),
      ),
    if (task.start case final start?)
      TaskDetail(icon: Icons.start, text: dateLabel(context, start.date)),
    for (final project in task.projects) TaskDetail(text: '$project'),
    for (final tag in task.contexts) TaskDetail(text: '$tag'),
    for (final field in _otherFields(task)) TaskDetail(text: '$field'),
  ];
}

/// Every kind of details in its own row.
List<Widget> _detailedRows(BuildContext context, TaskEntry entry) {
  final task = entry.task;
  final due = task.due;
  final time = task.time;
  return [
    if (task.projects.isNotEmpty)
      TaskDetail(
        icon: Icons.folder_outlined,
        text: task.projects.map((tag) => '$tag'.substring(1)).join(', '),
      ),
    if (task.contexts.isNotEmpty)
      TaskDetail(
        icon: Icons.alternate_email,
        text: task.contexts.map((tag) => '$tag'.substring(1)).join(', '),
      ),
    if (task.start case final start?)
      TaskDetail(icon: Icons.start, text: dateLabel(context, start.date)),
    if (due != null)
      Wrap(
        spacing: 8,
        children: [
          TaskDetail(
            icon: Icons.event,
            text: dateLabel(context, due.date),
            color: _dueColor(context, entry),
          ),
          if (time != null)
            TaskDetail(
              icon: Icons.schedule,
              text: timeLabel(context, time),
              color: _dueColor(context, entry),
            ),
        ],
      )
    else if (time != null)
      TaskDetail(icon: Icons.schedule, text: timeLabel(context, time)),
    if (task.est case final est?)
      TaskDetail(
        icon: Icons.timer_outlined,
        text: durationLabel(Texts.of(context), est.duration),
      ),
    if (task.rec case final rec?)
      TaskDetail(icon: Icons.repeat, text: rec.value),
    for (final field in _otherFields(task)) TaskDetail(text: '$field'),
  ];
}

/// A small text with an icon.
class TaskDetail extends StatelessWidget {
  final IconData? icon;
  final String text;
  final Color? color;

  const TaskDetail({super.key, this.icon, required this.text, this.color});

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
