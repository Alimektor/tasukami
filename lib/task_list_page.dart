import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/edit_task_sheet.dart';
import 'package:tasukami/filter_bar.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/settings_page.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_setup_page.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_sections.dart';
import 'package:tasukami/task_tile.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows tasks and lets the user add, complete, edit and delete them.
class TaskListPage extends ConsumerStatefulWidget {
  const TaskListPage({super.key});

  @override
  ConsumerState<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends ConsumerState<TaskListPage> {
  late final AppLifecycleListener _lifecycle;
  final _newTask = TextEditingController();
  final _newTaskFocus = FocusNode();

  TaskListNotifier get _tasks => ref.read(taskListProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Another program could change the file in the meantime.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _newTask.dispose();
    _newTaskFocus.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final (tasksError, filtersError) = await (
      _tasks.refresh(),
      ref.read(savedFiltersProvider.notifier).refresh(),
    ).wait;
    _showError(tasksError ?? filtersError);
  }

  Future<void> _toggle(TaskEntry entry) async =>
      _showError(await _tasks.toggle(entry));

  Future<void> _add() async {
    final line = _newTask.text.trim();
    if (line.isEmpty) return;
    _newTask.clear();
    final error = await _tasks.add(line);
    if (!mounted) return;
    // Do not lose the text if it was not saved.
    if (error != null && _newTask.text.isEmpty) _newTask.text = line;
    _showError(error);
    _newTaskFocus.requestFocus();
  }

  void _edit(TaskEntry entry) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => EditTaskSheet(
        task: entry.task,
        onSave: (task) => _tasks.edit(entry, '$task'),
        onDelete: () => _delete(entry),
      ),
    );
  }

  Future<void> _sync() async {
    try {
      final providers = await ref.read(syncProvidersProvider.future);
      if (!mounted) return;
      if (providers.isEmpty) return await SyncSetupPage.open(context);
    } catch (error) {
      return _showError(messageOf(error));
    }
    final error = await ref.read(syncProvider.notifier).sync();
    if (mounted) _showError(error ?? Texts.of(context).synchronized);
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (context) => const SettingsPage()),
    );
  }

  Future<String?> _delete(TaskEntry entry) async {
    final texts = Texts.of(context);
    final error = await _tasks.remove(entry);
    if (error == null) {
      _show(
        SnackBar(
          content: Text(texts.taskDeleted),
          persist: false,
          action: SnackBarAction(
            label: texts.undo,
            onPressed: () async => _showError(await _tasks.add(entry.line)),
          ),
        ),
      );
    }
    return error;
  }

  void _showError(String? message) {
    if (message != null) _show(SnackBar(content: Text(message)));
  }

  void _show(SnackBar snackBar) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(taskListProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: switch (tasks) {
              AsyncValue(hasValue: true, :final value) => _buildTasks(value!),
              AsyncValue(isLoading: true) => CatMessage(
                mood: CatMood.asleep,
                title: Texts.of(context).loadingTasks,
              ),
              AsyncValue(:final error) => CatMessage(
                mood: CatMood.worried,
                title: Texts.of(context).loadingFailed,
                text: messageOf(error!),
                action: Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: _openSettings,
                      child: Text(Texts.of(context).settings),
                    ),
                    FilledButton(
                      onPressed: _refresh,
                      child: Text(Texts.of(context).tryAgain),
                    ),
                  ],
                ),
              ),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTasks(List<TaskEntry> entries) {
    return Column(
      children: [
        _Header(
          entries: entries,
          actions: [
            if (ref.watch(syncProvider).isRunning)
              SizedBox.square(
                dimension: 48,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    semanticsLabel: Texts.of(context).synchronizing,
                  ),
                ),
              )
            else
              IconButton(
                tooltip: Texts.of(context).synchronize,
                onPressed: _sync,
                icon: const Icon(Icons.sync),
              ),
            IconButton(
              tooltip: Texts.of(context).refresh,
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: Texts.of(context).settings,
              onPressed: _openSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: FilterBar(),
        ),
        Expanded(child: _buildList(ref.watch(sectionsProvider))),
        Padding(padding: const EdgeInsets.all(16), child: _buildNewTask()),
      ],
    );
  }

  Widget _buildNewTask() {
    return TextField(
      key: const ValueKey('new task'),
      controller: _newTask,
      focusNode: _newTaskFocus,
      // Unlike onSubmitted, keeps the keyboard open for the next task.
      onEditingComplete: _add,
      decoration: InputDecoration(
        hintText: Texts.of(context).newTaskHint,
        suffixIcon: IconButton(
          tooltip: Texts.of(context).add,
          onPressed: _add,
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildList(List<TaskSection> sections) {
    if (sections.isEmpty) {
      return ref.watch(filterProvider).filter != null
          ? CatMessage(
              mood: CatMood.awake,
              title: Texts.of(context).noMatchingTasks,
            )
          : CatMessage(
              mood: CatMood.asleep,
              title: Texts.of(context).noTasks,
              text: Texts.of(context).noTasksHint,
            );
    }
    final titleStyle = Theme.of(context).textTheme.titleSmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return CustomScrollView(
      slivers: [
        for (final (:title, :entries) in sections) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            sliver: SliverToBoxAdapter(
              child: Semantics(
                header: true,
                child: Text(
                  Texts.of(context).sectionCount(title, entries.length),
                  style: titleStyle,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.separated(
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final entry = entries[index];
                return TaskTile(
                  key: ValueKey(entry),
                  entry: entry,
                  onToggle: () => _toggle(entry),
                  onEdit: () => _edit(entry),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final List<TaskEntry> entries;
  final List<Widget> actions;

  const _Header({required this.entries, required this.actions});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final left = entries.pending.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 16, 8),
      child: Row(
        children: [
          Cat(
            mood: switch (left) {
              _ when entries.isEmpty => CatMood.asleep,
              0 => CatMood.happy,
              _ => CatMood.awake,
            },
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(switch (left) {
                  _ when entries.isEmpty => 'Tasukami',
                  0 => Texts.of(context).allDone,
                  _ => Texts.of(context).tasksLeft(left),
                }, style: theme.textTheme.headlineSmall),
                if (entries.isNotEmpty)
                  Text(
                    Texts.of(context)
                        .tasksDone(entries.length - left, entries.length),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
