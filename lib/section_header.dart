import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/day_plan_page.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/today_tasks.dart';
import 'package:tasukami_core/tasukami_core.dart';

String sectionLabel(BuildContext context, TaskGroupTitle title) {
  final texts = Texts.of(context);
  return switch (title) {
    (kind: _, value: final TaskDate date) => dateLabel(context, date),
    (kind: TaskGroupKind.hour, value: final int hour) => TimeOfDay(
      hour: hour,
      minute: 0,
    ).format(context),
    (kind: _, value: final Priority priority) => texts.priorityName(
      priority.code,
    ),
    (kind: _, value: final String tag) => tag.substring(1),
    (kind: TaskGroupKind.overdue, value: _) => texts.overdue,
    (kind: TaskGroupKind.noTime, value: _) => texts.noTime,
    (kind: TaskGroupKind.noPriority, value: _) => texts.noPriority,
    (kind: TaskGroupKind.noProject, value: _) => texts.noProject,
    (kind: TaskGroupKind.noContext, value: _) => texts.noContext,
    (kind: TaskGroupKind.done, value: _) => texts.done,
    _ => texts.noDate,
  };
}

/// The title of a section with its number of tasks and a button. A line above it
/// separates the section from the previous one.
class SectionHeader extends ConsumerWidget {
  final TaskGroup section;

  /// Whether tasks are visible, or `null` if they always are.
  final bool? isOpen;
  final VoidCallback? onToggle;

  const SectionHeader(this.section, {super.key, this.isOpen, this.onToggle});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final entries = section.entries;
    final hasMove =
        section.title.kind == TaskGroupKind.overdue &&
        ref.setting(AppSettings.overdueTasks) ==
            OverdueTasks.sectionWithButton &&
        entries.dueBeforeToday().isNotEmpty;
    final texts = Texts.of(context);
    final title = Semantics(
      header: true,
      expanded: isOpen,
      child: Text(
        texts.sectionCount(
          sectionLabel(context, section.title),
          entries.length,
        ),
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: section.title.kind == TaskGroupKind.overdue
              ? theme.colorScheme.error
              : theme.colorScheme.primary,
        ),
      ),
    );
    return Container(
      margin: const EdgeInsets.only(top: 12),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: isOpen == null
                ? title
                : InkWell(
                    onTap: onToggle,
                    borderRadius: BorderRadius.circular(16),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          Flexible(child: title),
                          Icon(isOpen! ? Icons.expand_less : Icons.expand_more),
                        ],
                      ),
                    ),
                  ),
          ),
          if (hasMove) ...[
            IconButton(
              tooltip: texts.dayPlan,
              onPressed: () => DayPlanPage.open(context),
              icon: const Icon(Icons.event_available_outlined),
            ),
            TextButton(
              onPressed: () => ref
                  .read(taskActionsProvider)
                  .moveToToday(entries.dueBeforeToday()),
              child: Text(texts.moveToToday),
            ),
          ],
          // With a filter, there can be other completed tasks.
          if (section.title.kind == TaskGroupKind.done)
            TextButton(
              onPressed: () => ref
                  .read(taskActionsProvider)
                  .archive(
                    (ref.read(taskListProvider).value ?? const [])
                        .completed
                        .length,
                  ),
              child: Text(texts.archive),
            ),
        ],
      ),
    );
  }
}
