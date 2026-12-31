import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/task_choices.dart';
import 'package:tasukami/task_edit.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// A part of a task that has choices below the text.
enum _Part { due, priority, start, repeat, estimate }

/// One field with a task in the TODO.txt format, and buttons that change it.
///
/// Every line is a new task. Then buttons change all of them.
class QuickPanel extends ConsumerStatefulWidget {
  /// The line to change, or `null` to add tasks.
  final String? line;

  /// Saves the text. Returns an error message, or `null`.
  final Future<String?> Function(String text) onSave;

  /// What a new task has from the beginning.
  final TaskItem? template;

  const QuickPanel({super.key, this.line, this.template, required this.onSave});

  @override
  ConsumerState<QuickPanel> createState() => _QuickPanelState();
}

class _QuickPanelState extends ConsumerState<QuickPanel> {
  late final _line = TextEditingController.fromValue(switch (widget.line) {
    final line? => TextEditingValue(text: line),
    null => _newLine,
  });
  final _focus = FocusNode();
  _Part? _part;
  String? _error;
  bool _isBusy = false;
  bool _wasList = false;

  List<String> get _lines => linesOf(_line.text);

  /// Whether there are several new tasks.
  bool get _isList => widget.line == null && _lines.length > 1;

  /// The text is typed before the fields.
  TextEditingValue get _newLine {
    final fields = '${widget.template ?? ''}';
    return TextEditingValue(
      text: fields.isEmpty ? '' : ' $fields',
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  @override
  void dispose() {
    _line.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final line = _line.text.trim();
    if (_isBusy) return;
    if (line.isEmpty) {
      setState(() => _error = Texts.of(context).emptyTask);
      return;
    }
    setState(() => _isBusy = true);
    final error = await widget.onSave(line);
    // The user could close the panel in the meantime.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (error == null && widget.line != null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _isBusy = false;
      _error = error;
      if (error != null) return;
      _part = null;
      _wasList = false;
      _line.value = _newLine;
    });
    _focus.requestFocus();
  }

  void _onChanged(String text) {
    final replaced = replaceDateWord(text, _line.selection.baseOffset);
    if (replaced != null) _setText(replaced.text, replaced.cursor);
    final isList = _isList;
    if (isList && !_wasList) _applyTemplate();
    _wasList = isList;
    setState(() => _error = null);
  }

  /// Gives the due date of the template to all pasted tasks. Until now it was
  /// only at the end of the text.
  void _applyTemplate() {
    final due = widget.template?.due?.date;
    if (due == null) return;
    final fields = ' ${widget.template}';
    var text = _line.text;
    if (text.endsWith(fields)) {
      text = text.substring(0, text.length - fields.length);
    }
    final lines = [
      for (final line in linesOf(text))
        if (TaskItem.parse(line) case final task when task.due == null)
          '${task.withDue(due)}'
        else
          line,
    ].join('\n');
    _setText(lines, lines.length);
  }

  void _setText(String text, int cursor) => _line.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: cursor),
  );

  void _change(TaskItem Function(TaskItem task) change) => setState(() {
    final tasks = _isList ? _lines : [_line.text];
    final text = [for (final line in tasks) '${change(TaskItem.parse(line))}']
        .join('\n');
    _setText(text, text.length);
    _error = null;
    _focus.requestFocus();
  });

  /// Starts a new tag at the cursor. Its name is typed or chosen below.
  void _startTag(String sign) => setState(() {
    final text = _line.text;
    final offset = _line.selection.baseOffset;
    final cursor = offset < 0 ? text.length : offset;
    final needsSpace = cursor > 0 && text[cursor - 1].trim().isNotEmpty;
    final word = needsSpace ? ' $sign' : sign;
    _setText(text.replaceRange(cursor, cursor, word), cursor + word.length);
    _part = null;
    _focus.requestFocus();
  });

  void _finishTag(int start, String tag) => setState(() {
    final cursor = _line.selection.baseOffset;
    _setText(
      _line.text.replaceRange(start, cursor, '$tag '),
      start + tag.length + 1,
    );
    _focus.requestFocus();
  });

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final lines = _lines;
    final isList = _isList;
    final task = TaskItem.parse(isList ? lines.first : _line.text);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            ListenableBuilder(
              listenable: _line,
              builder: (context, _) => _buildTags(),
            ),
            TextField(
              key: const ValueKey('quick panel'),
              controller: _line,
              focusNode: _focus,
              autofocus: true,
              minLines: 1,
              maxLines: 5,
              textInputAction: TextInputAction.done,
              onChanged: _onChanged,
              // Unlike onSubmitted, keeps the keyboard open for the next task.
              onEditingComplete: _save,
              decoration: InputDecoration(
                labelText: widget.line == null ? texts.newTask : texts.editTask,
                hintText: texts.newTaskHint,
                errorText: _error,
                errorMaxLines: 5,
              ),
            ),
            if (_part case final part?) _buildChoices(part, task),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    children: [
                      _button(_Part.due, Icons.event, texts.dueDate),
                      _button(
                        _Part.priority,
                        Icons.flag_outlined,
                        texts.priority,
                      ),
                      IconButton(
                        tooltip: texts.project,
                        onPressed: () => _startTag('+'),
                        icon: const Icon(Icons.folder_outlined),
                      ),
                      IconButton(
                        tooltip: texts.context,
                        onPressed: () => _startTag('@'),
                        icon: const Icon(Icons.alternate_email),
                      ),
                      _button(_Part.start, Icons.start, texts.startDate),
                      _button(_Part.repeat, Icons.repeat, texts.repeat),
                      _button(
                        _Part.estimate,
                        Icons.timer_outlined,
                        texts.estimate,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _isBusy ? null : _save,
                  child: Text(
                    widget.line != null
                        ? texts.save
                        : isList
                        ? texts.addSeveral(lines.length)
                        : texts.add,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(_Part part, IconData icon, String tooltip) => IconButton(
    tooltip: tooltip,
    isSelected: _part == part,
    onPressed: () => setState(() => _part = _part == part ? null : part),
    icon: Icon(icon),
  );

  Widget _buildChoices(_Part part, TaskItem task) => switch (part) {
    _Part.due => DateChoices(task: task, onChange: _change),
    _Part.priority => PriorityChoices(task: task, onChange: _change),
    _Part.start => DateChoices(task: task, onChange: _change, isStart: true),
    _Part.repeat => RepeatChoices(task: task, onChange: _change),
    _Part.estimate => EstimateChoices(task: task, onChange: _change),
  };

  /// Existing projects or contexts for the one that is being typed.
  Widget _buildTags() {
    final typed = tagAt(_line.text, _line.selection.baseOffset);
    if (typed == null) return const SizedBox.shrink();
    final (:projects, :contexts) = ref.watch(tagsProvider);
    final word = typed.word.toLowerCase();
    final tags = [
      for (final tag in word.startsWith('+') ? projects : contexts)
        if (tag != typed.word && tag.toLowerCase().startsWith(word)) tag,
    ];
    if (tags.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (final tag in tags)
            ActionChip(
              label: Text(tag),
              onPressed: () => _finishTag(typed.start, tag),
            ),
        ],
      ),
    );
  }
}
