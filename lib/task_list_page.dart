import 'package:flutter/material.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows tasks and lets the user add, complete, edit and delete them.
class TaskListPage extends StatefulWidget {
  final Future<TaskStore> Function() openStore;

  const TaskListPage({super.key, required this.openStore});

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  final _newTask = TextEditingController();
  final _newTaskFocus = FocusNode();
  late final AppLifecycleListener _lifecycle;
  TaskService? _service;
  Object? _openError;

  @override
  void initState() {
    super.initState();
    // Another program could change the file in the meantime.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _open();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _newTask.dispose();
    _newTaskFocus.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    try {
      final service = await TaskService.open(await widget.openStore());
      if (mounted) setState(() => _service = service);
    } catch (error) {
      if (mounted) setState(() => _openError = error);
    }
  }

  void _retryOpen() {
    setState(() => _openError = null);
    _open();
  }

  Future<void> _refresh() async {
    if (_service != null) await _run((service) => service.refresh());
  }

  /// Runs [action], shows its error if any, and updates the list.
  ///
  /// Returns whether [action] succeeded.
  Future<bool> _run(Future<void> Function(TaskService service) action) async {
    final service = _service!;
    Object? failure;
    try {
      await action(service);
    } catch (error) {
      failure = error;
      if (error is TaskConflictException) {
        // Show the current tasks, so that the user can try again.
        try {
          await service.refresh();
        } catch (_) {
          // The original error is more important.
        }
      }
    }
    if (!mounted) return failure == null;
    setState(() {});
    if (failure != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_messageOf(failure))));
    }
    return failure == null;
  }

  static String _messageOf(Object error) => switch (error) {
    TaskConflictException(:final message) => message,
    ArgumentError(:final message) => 'Invalid task: $message',
    _ => '$error',
  };

  Future<void> _add() async {
    final line = _newTask.text.trim();
    if (line.isEmpty) return;
    _newTask.clear();
    final isAdded = await _run((service) => service.add(TaskItem.parse(line)));
    if (!mounted) return;
    // Do not lose the text if it was not saved.
    if (!isAdded && _newTask.text.isEmpty) _newTask.text = line;
    _newTaskFocus.requestFocus();
  }

  Future<void> _toggle(TaskEntry entry) => _run(
    (service) => _isCompleted(entry)
        ? service.uncomplete(entry)
        : service.complete(entry),
  );

  Future<void> _edit(TaskEntry entry) async {
    var line = entry.line;
    final action = await showDialog<_EditAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit task'),
        content: TextFormField(
          initialValue: line,
          autofocus: true,
          onChanged: (value) => line = value,
          onFieldSubmitted: (_) => Navigator.pop(context, _EditAction.save),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _EditAction.delete),
            child: const Text('Delete'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _EditAction.save),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (action) {
      case _EditAction.save when line != entry.line:
        await _run((service) => service.update(entry, TaskItem.parse(line)));
      case _EditAction.delete:
        await _run((service) => service.remove(entry));
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasukami'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _service == null ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    final error = _openError;
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_messageOf(error), textAlign: TextAlign.center),
            TextButton(onPressed: _retryOpen, child: const Text('Try again')),
          ],
        ),
      );
    }
    final service = _service;
    if (service == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final entries = [
      ...service.entries.pending.sortedByDue(),
      ...service.entries.completed,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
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
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? const Center(child: Text('No tasks'))
              : ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return _TaskTile(
                      key: ValueKey(entry),
                      entry: entry,
                      onToggle: () => _toggle(entry),
                      onEdit: () => _edit(entry),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

enum _EditAction { save, delete }

bool _isCompleted(TaskEntry entry) =>
    entry.task.completion == Completion.completed;

class _TaskTile extends StatelessWidget {
  final TaskEntry entry;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  const _TaskTile({
    super.key,
    required this.entry,
    required this.onToggle,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final task = entry.task;
    final isCompleted = _isCompleted(entry);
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
