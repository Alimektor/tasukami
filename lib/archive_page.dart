import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/archive_provider.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/error_message.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/page_body.dart';
import 'package:tasukami/section_header.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_text.dart';
import 'package:tasukami/task_tile.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows archived tasks. Completed ones that are not archived yet are here too
/// if they are hidden in the list.
class ArchivePage extends ConsumerWidget {
  const ArchivePage({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (context) => const ArchivePage()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final archive = ref.watch(archiveProvider);
    final isHidden =
        ref.setting(AppSettings.doneTasks) == DoneTasks.archiveView;
    final done = isHidden
        ? (ref.watch(taskListProvider).value ?? const <TaskEntry>[]).completed
              .sortedByCompletionDate(ascending: false)
        : const <TaskEntry>[];

    return Scaffold(
      appBar: AppBar(title: Text(texts.archive)),
      body: PageBody(
        child: switch (archive) {
          AsyncValue(hasValue: true, value: final entries!) =>
            entries.isEmpty && done.isEmpty
                ? CatMessage(
                    mood: CatMood.asleep,
                    title: texts.emptyArchive,
                    text: texts.emptyArchiveHelp,
                  )
                : _buildList(done, entries),
          AsyncValue(:final error?) => CatMessage(
            mood: CatMood.worried,
            title: texts.loadingFailed,
            text: messageOf(error),
            action: FilledButton(
              onPressed: () => ref.invalidate(archiveProvider),
              child: Text(texts.tryAgain),
            ),
          ),
          _ => CatMessage(mood: CatMood.asleep, title: texts.loadingTasks),
        },
      ),
    );
  }

  Widget _buildList(List<TaskEntry> done, List<TaskEntry> archived) =>
      CustomScrollView(
        slivers: [
          if (done.isNotEmpty) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 16, 0),
              sliver: SliverToBoxAdapter(
                child: SectionHeader((
                  title: (kind: TaskGroupKind.done, value: null),
                  entries: done,
                )),
              ),
            ),
            _buildTasks(done, TaskTile.new),
          ],
          _buildTasks(archived, _ArchivedTile.new),
        ],
      );

  static Widget _buildTasks(
    List<TaskEntry> entries,
    Widget Function(TaskEntry entry) build,
  ) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    sliver: SliverList.separated(
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) => build(entries[index]),
    ),
  );
}

class _ArchivedTile extends ConsumerWidget {
  final TaskEntry entry;

  const _ArchivedTile(this.entry);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = entry.task;
    final text = task.content.value;
    final date = task.completionDate;
    return Card(
      child: ListTile(
        title: TaskText(text.isEmpty ? entry.line : text, maxLines: 3),
        subtitle: Wrap(
          spacing: 8,
          children: [
            if (date != null)
              TaskDetail(icon: Icons.check, text: dateLabel(context, date)),
            for (final tag in task.projects) TaskDetail(text: '$tag'),
            for (final tag in task.contexts) TaskDetail(text: '$tag'),
          ],
        ),
        trailing: IconButton(
          tooltip: Texts.of(context).returnTask,
          onPressed: () => ref.read(taskActionsProvider).returnTask(entry),
          icon: const Icon(Icons.unarchive_outlined),
        ),
      ),
    );
  }
}
