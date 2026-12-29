import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/edit_task_dialog.dart';
import 'package:tasukami/filter_bar.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/task_list_provider.dart';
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
    showDialog<void>(
      context: context,
      builder: (context) => EditTaskDialog(
        line: entry.line,
        onSave: (line) => _tasks.edit(entry, line),
        onDelete: () => _tasks.remove(entry),
      ),
    );
  }

  void _showError(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(taskListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasukami'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: tasks.hasValue ? _refresh : null,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: switch (tasks) {
          AsyncValue(hasValue: true) => _buildTasks(),
          AsyncValue(isLoading: true) => const Center(
            child: CircularProgressIndicator(),
          ),
          AsyncValue(:final error) => _buildError(messageOf(error!)),
        },
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: _refresh, child: const Text('Try again')),
        ],
      ),
    );
  }

  Widget _buildTasks() {
    return Column(
      children: [
        Padding(padding: const EdgeInsets.all(16), child: _buildNewTask()),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: FilterBar(),
        ),
        Expanded(child: _buildList(ref.watch(visibleTasksProvider))),
      ],
    );
  }

  Widget _buildNewTask() {
    return TextField(
      key: const ValueKey('new task'),
      controller: _newTask,
      focusNode: _newTaskFocus,
      onSubmitted: (_) => _add(),
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        hintText: '(A) Call mom +family @phone due:2026-12-31',
        suffixIcon: IconButton(
          tooltip: 'Add',
          onPressed: _add,
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildList(List<TaskEntry> entries) {
    if (entries.isEmpty) {
      final isFiltered = ref.watch(filterProvider).filter != null;
      return Center(child: Text(isFiltered ? 'No matching tasks' : 'No tasks'));
    }
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return TaskTile(
          key: ValueKey(entry),
          entry: entry,
          onToggle: () => _toggle(entry),
          onEdit: () => _edit(entry),
        );
      },
    );
  }
}
