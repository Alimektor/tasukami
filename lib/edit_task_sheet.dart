import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/task_draft.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Edits or deletes a task. Stays open with the error if a change fails.
class EditTaskSheet extends StatefulWidget {
  final TaskItem task;

  /// Saves the task. Returns an error message, or `null`.
  final Future<String?> Function(TaskItem task) onSave;

  /// Deletes the task. Returns an error message, or `null`.
  final Future<String?> Function() onDelete;

  const EditTaskSheet({
    super.key,
    required this.task,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<EditTaskSheet> createState() => _EditTaskSheetState();
}

class _EditTaskSheetState extends State<EditTaskSheet> {
  late final TaskDraft _initial = draftOf(widget.task);
  late final _text = TextEditingController(text: _initial.text);
  late Priority _priority = _initial.priority;
  late TaskDate? _due = _initial.due;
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
    // The user could close the sheet in the meantime.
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
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _error = Texts.of(context).emptyTask);
      return;
    }
    final draft = (text: text, priority: _priority, due: _due);
    if (draft == _initial) {
      Navigator.pop(context);
      return;
    }
    _run(() => widget.onSave(applyDraft(widget.task, draft)));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final current = _due?.value ?? now;
    final first = DateTime(now.year - 1);
    final last = DateTime(now.year + 10, 12, 31);
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: current.isBefore(first) ? current : first,
      lastDate: current.isAfter(last) ? current : last,
    );
    if (date != null && mounted) setState(() => _due = TaskDate(date));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = PriorityColors.of(context);
    final today = TaskDate(DateTime.now());
    final quickDates = [today, today.addDays(1)];
    final due = _due;
    final isOtherDate = due != null && !quickDates.contains(due);

    return SafeArea(
      child: SingleChildScrollView(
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
            Text(Texts.of(context).editTask, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('edit text'),
              controller: _text,
              decoration: InputDecoration(
                helperText: Texts.of(context).tagsHint,
                errorText: _error,
                errorMaxLines: 5,
              ),
              // Unlike onSubmitted, keeps the focus if saving fails.
              onEditingComplete: _save,
            ),
            const SizedBox(height: 16),
            Text(Texts.of(context).dueDate, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(Texts.of(context).noDate),
                  selected: due == null,
                  onSelected: (_) => setState(() => _due = null),
                ),
                for (final date in quickDates)
                  ChoiceChip(
                    label: Text(dateLabel(context, date)),
                    selected: due == date,
                    onSelected: (_) => setState(() => _due = date),
                  ),
                ChoiceChip(
                  label: Text(
                    isOtherDate
                        ? dateLabel(context, due)
                        : Texts.of(context).pickDate,
                  ),
                  selected: isOtherDate,
                  onSelected: (_) => _pickDate(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(Texts.of(context).priority, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final priority in {
                  Priority.noPriority,
                  Priority.A,
                  Priority.B,
                  Priority.C,
                  // Another program can use other letters.
                  _initial.priority,
                })
                  ChoiceChip(
                    showCheckmark: false,
                    avatar: priority == Priority.noPriority
                        ? null
                        : Icon(Icons.flag, color: colors.colorOf(priority)),
                    label: Text(
                      priority == Priority.noPriority
                          ? Texts.of(context).none
                          : priority.code,
                    ),
                    selected: _priority == priority,
                    onSelected: (_) => setState(() => _priority = priority),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                TextButton(
                  onPressed: _isBusy ? null : () => _run(widget.onDelete),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  child: Text(Texts.of(context).delete),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(Texts.of(context).cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _isBusy ? null : _save,
                  child: Text(Texts.of(context).save),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
