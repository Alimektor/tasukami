import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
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

  const SectionHeader(this.section, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final (:title, :entries) = section;
    final hasButton =
        title.kind == SectionKind.overdue &&
        ref.setting(AppSettings.overdueTasks) ==
            OverdueTasks.sectionWithButton &&
        entries.dueBeforeToday().isNotEmpty;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                Texts.of(context)
                    .sectionCount(sectionLabel(context, title), entries.length),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (hasButton)
            TextButton(
              onPressed: () => ref
                  .read(taskActionsProvider)
                  .moveToToday(entries.dueBeforeToday()),
              child: Text(Texts.of(context).moveToToday),
            ),
        ],
      ),
    );
  }
}
