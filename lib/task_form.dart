import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/task_choices.dart';
import 'package:tasukami/task_edit.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows all parts of a task separately. Stays open with the error if a change
/// fails.
class TaskForm extends ConsumerStatefulWidget {
  /// The task to change, or `null` to add a new one.
  final TaskItem? task;

  /// Saves the task. Returns an error message, or `null`.
  final Future<String?> Function(TaskItem task) onSave;

  /// Deletes the task. Returns an error message, or `null`.
  final Future<String?> Function()? onDelete;

  /// What a new task has from the beginning.
  final TaskItem? template;

  const TaskForm({
    super.key,
    this.task,
    this.template,
    required this.onSave,
    this.onDelete,
  });

  @override
  ConsumerState<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<TaskForm> {
  late TaskItem _task = widget.task ?? widget.template ?? TaskItem.parse('');
  late final _text = TextEditingController(text: _task.content.value);
  String? _error;
  bool _isBusy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    final error = await action();
    // The user could close the form in the meantime.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (error == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _error = error;
      _isBusy = false;
    });
  }

  void _save() {
    final String text;
    try {
      text = resolveDates(_text.text.trim());
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    final task = _task.withText(text);
    if ('$task' == '${widget.task}') {
      Navigator.pop(context);
    } else if (task.content.value.isEmpty &&
        task.projects.isEmpty &&
        task.contexts.isEmpty) {
      setState(() => _error = Texts.of(context).emptyTask);
    } else {
      _run(() => widget.onSave(task));
    }
  }

  void _change(TaskItem Function(TaskItem task) change) =>
      setState(() => _task = change(_task));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    final (:projects, :contexts) = ref.watch(tagsProvider);
    final onDelete = widget.onDelete;

    List<Widget> part(String title, Widget child) => [
      const SizedBox(height: 16),
      Semantics(
        header: true,
        child: Text(title, style: theme.textTheme.labelLarge),
      ),
      const SizedBox(height: 8),
      child,
    ];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.task == null ? texts.newTask : texts.editTask,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('task text'),
                      controller: _text,
                      autofocus: widget.task == null,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: texts.taskText,
                        errorText: _error,
                        errorMaxLines: 5,
                      ),
                      // Unlike onSubmitted, keeps the focus if saving fails.
                      onEditingComplete: _save,
                    ),
                    ...part(
                      texts.dueDate,
                      DateChoices(task: _task, onChange: _change),
                    ),
                    ...part(
                      texts.priority,
                      PriorityChoices(task: _task, onChange: _change),
                    ),
                    ...part(
                      texts.projects,
                      TagChoices(
                        sign: '+',
                        known: projects,
                        selected: {for (final tag in _task.projects) '$tag'},
                        onChanged: (tags) => _change(
                          (task) => task.copyWith(
                            projects: TaskItem.parse(tags.join(' ')).projects,
                          ),
                        ),
                      ),
                    ),
                    ...part(
                      texts.contexts,
                      TagChoices(
                        sign: '@',
                        known: contexts,
                        selected: {for (final tag in _task.contexts) '$tag'},
                        onChanged: (tags) => _change(
                          (task) => task.copyWith(
                            contexts: TaskItem.parse(tags.join(' ')).contexts,
                          ),
                        ),
                      ),
                    ),
                    ...part(
                      texts.startDate,
                      DateChoices(
                        task: _task,
                        onChange: _change,
                        isStart: true,
                      ),
                    ),
                    ...part(
                      texts.repeat,
                      RepeatChoices(task: _task, onChange: _change),
                    ),
                    ...part(
                      texts.estimate,
                      EstimateChoices(task: _task, onChange: _change),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (onDelete != null)
                  TextButton(
                    onPressed: _isBusy ? null : () => _run(onDelete),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    child: Text(texts.delete),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(texts.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _isBusy ? null : _save,
                  child: Text(texts.save),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
