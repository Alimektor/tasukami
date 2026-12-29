import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_sections.dart';
import 'package:tasukami_core/tasukami_core.dart';

String sectionLabel(BuildContext context, SectionTitle title) {
  final texts = Texts.of(context);
  return switch (title) {
    (kind: _, value: final TaskDate date) => dateLabel(context, date),
    (kind: _, value: final Priority priority) => texts.priorityName(
      priority.code,
    ),
    (kind: _, value: final String tag) => tag.substring(1),
    (kind: SectionKind.overdue, value: _) => texts.overdue,
    (kind: SectionKind.noPriority, value: _) => texts.noPriority,
    (kind: SectionKind.noProject, value: _) => texts.noProject,
    (kind: SectionKind.noContext, value: _) => texts.noContext,
    (kind: SectionKind.done, value: _) => texts.done,
    _ => texts.noDate,
  };
}

/// The title of a section with its number of tasks and a button.
class SectionHeader extends ConsumerWidget {
  final TaskSection section;

  /// Whether tasks are visible, or `null` if they always are.
  final bool? isOpen;
  final VoidCallback? onToggle;

  const SectionHeader(this.section, {super.key, this.isOpen, this.onToggle});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final entries = section.entries;
    final hasMove =
        section.title.kind == SectionKind.overdue &&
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
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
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
                          title,
                          Icon(isOpen! ? Icons.expand_less : Icons.expand_more),
                        ],
                      ),
                    ),
                  ),
          ),
          if (hasMove)
            TextButton(
              onPressed: () => ref
                  .read(taskActionsProvider)
                  .moveToToday(entries.dueBeforeToday()),
              child: Text(texts.moveToToday),
            ),
          // With a filter, there can be other completed tasks.
          if (section.title.kind == SectionKind.done)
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
