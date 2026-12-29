import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/duration_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/task_edit.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Returns a changed task.
typedef ChangeTask = void Function(TaskItem Function(TaskItem task) change);

/// Chips for one part of a task.
class _Chips extends StatelessWidget {
  final List<Widget> children;

  const _Chips(this.children);

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: children);
}

/// Chooses a date, and also time if it is the due one.
class DateChoices extends StatelessWidget {
  final TaskItem task;
  final ChangeTask onChange;

  /// Whether it is the start date.
  final bool isStart;

  const DateChoices({
    super.key,
    required this.task,
    required this.onChange,
    this.isStart = false,
  });

  void _set(TaskDate? date) => onChange((task) {
    if (!isStart) return task.withDueDate(date);
    return date == null ? task.withField('t', null) : task.withStart(date);
  });

  Future<void> _pickDate(BuildContext context, TaskDate? date) async {
    final now = DateTime.now();
    final current = date?.value ?? now;
    final first = DateTime(now.year - 1);
    final last = DateTime(now.year + 10, 12, 31);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: current.isBefore(first) ? current : first,
      lastDate: current.isAfter(last) ? current : last,
    );
    if (picked != null) _set(TaskDate(picked));
  }

  Future<void> _pickTime(BuildContext context, TimeField? time) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: time == null
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay(hour: time.hour, minute: time.minute),
    );
    if (picked == null) return;
    final field = TimeField(hour: picked.hour, minute: picked.minute);
    onChange((task) => task.withTime(field));
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final date = isStart ? task.start?.date : task.due?.date;
    final time = task.time;
    final today = TaskDate(DateTime.now());
    final quick = {today: texts.today, today.addDays(1): texts.tomorrow};
    quick.putIfAbsent(parseDateWord('sat')!, () => texts.saturday);
    quick.putIfAbsent(parseDateWord('mon')!, () => texts.nextWeek);
    final isOther = date != null && !quick.containsKey(date);
    return _Chips([
      ChoiceChip(
        label: Text(texts.noDate),
        selected: date == null,
        onSelected: (_) => _set(null),
      ),
      for (final MapEntry(key: day, value: name) in quick.entries)
        ChoiceChip(
          label: Text(name),
          selected: day == date,
          onSelected: (_) => _set(day),
        ),
      ChoiceChip(
        avatar: isOther ? null : const Icon(Icons.calendar_month),
        label: Text(isOther ? dateLabel(context, date) : texts.pickDate),
        selected: isOther,
        onSelected: (_) => _pickDate(context, date),
      ),
      if (!isStart)
        InputChip(
          avatar: time == null ? const Icon(Icons.schedule) : null,
          label: Text(time?.value ?? texts.time),
          selected: time != null,
          onPressed: () => _pickTime(context, time),
          deleteButtonTooltipMessage: texts.remove,
          onDeleted: time == null
              ? null
              : () => onChange((task) => task.withTime(null)),
        ),
    ]);
  }
}

class PriorityChoices extends StatelessWidget {
  final TaskItem task;
  final ChangeTask onChange;

  const PriorityChoices({
    super.key,
    required this.task,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final colors = PriorityColors.of(context);
    return _Chips([
      for (final priority in {
        Priority.noPriority,
        Priority.A,
        Priority.B,
        Priority.C,
        // Another program can use other letters.
        task.priority,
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
          selected: task.priority == priority,
          onSelected: (_) =>
              onChange((task) => task.copyWith(priority: priority)),
        ),
    ]);
  }
}

class RepeatChoices extends StatelessWidget {
  final TaskItem task;
  final ChangeTask onChange;

  const RepeatChoices({super.key, required this.task, required this.onChange});

  static RecField _with(RecField rec, {required bool isStrict}) =>
      RecField(interval: rec.interval, unit: rec.unit, isStrict: isStrict);

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final rec = task.rec;
    final isStrict = rec?.isStrict ?? false;
    final usual = {
      RecUnit.day: texts.everyDay,
      RecUnit.week: texts.everyWeek,
      RecUnit.month: texts.everyMonth,
      RecUnit.year: texts.everyYear,
    };
    final isUsual = rec != null && rec.interval == 1 && usual[rec.unit] != null;
    void set(RecField? rec) => onChange((task) => task.withField('rec', rec));
    return _Chips([
      ChoiceChip(
        label: Text(texts.never),
        selected: rec == null,
        onSelected: (_) => set(null),
      ),
      for (final MapEntry(key: unit, value: name) in usual.entries)
        ChoiceChip(
          label: Text(name),
          selected: isUsual && rec.unit == unit,
          onSelected: (_) =>
              set(RecField(interval: 1, unit: unit, isStrict: isStrict)),
        ),
      if (rec != null && !isUsual)
        ChoiceChip(label: Text(rec.value), selected: true, onSelected: (_) {}),
      if (rec != null)
        FilterChip(
          label: Text(texts.fromDueDate),
          tooltip: texts.fromDueDateHelp,
          selected: isStrict,
          onSelected: (isStrict) => set(_with(rec, isStrict: isStrict)),
        ),
    ]);
  }
}

class EstimateChoices extends StatelessWidget {
  final TaskItem task;
  final ChangeTask onChange;

  const EstimateChoices({
    super.key,
    required this.task,
    required this.onChange,
  });

  Future<void> _pick(BuildContext context, Duration? current) async {
    final picked = await showDialog<Duration>(
      context: context,
      builder: (context) => _DurationDialog(current),
    );
    if (picked == null) return;
    onChange((task) => task.withField('est', EstField(picked)));
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final current = task.est?.duration;
    const usual = [
      Duration(minutes: 15),
      Duration(minutes: 30),
      Duration(hours: 1),
      Duration(hours: 2),
    ];
    final isOther = current != null && !usual.contains(current);
    return _Chips([
      ChoiceChip(
        label: Text(texts.none),
        selected: current == null,
        onSelected: (_) => onChange((task) => task.withField('est', null)),
      ),
      for (final duration in usual)
        ChoiceChip(
          label: Text(durationLabel(texts, duration)),
          selected: duration == current,
          onSelected: (_) =>
              onChange((task) => task.withField('est', EstField(duration))),
        ),
      ChoiceChip(
        label: Text(isOther ? durationLabel(texts, current) : texts.other),
        selected: isOther,
        onSelected: (_) => _pick(context, current),
      ),
    ]);
  }
}

class _DurationDialog extends StatefulWidget {
  final Duration? value;

  const _DurationDialog(this.value);

  @override
  State<_DurationDialog> createState() => _DurationDialogState();
}

class _DurationDialogState extends State<_DurationDialog> {
  late String _text = switch (widget.value) {
    final value? => EstField(value).value,
    null => '',
  };
  bool _isWrong = false;

  void _save() {
    final field = EstField.tryParse(_text.trim());
    if (field != null) return Navigator.pop(context, field.duration);
    setState(() => _isWrong = true);
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return AlertDialog(
      title: Text(texts.estimate),
      content: TextFormField(
        initialValue: _text,
        autofocus: true,
        decoration: InputDecoration(
          labelText: texts.estimate,
          helperText: texts.estimateHelp,
          errorText: _isWrong ? texts.estimateHelp : null,
        ),
        onChanged: (value) => _text = value,
        onEditingComplete: _save,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(texts.save)),
      ],
    );
  }
}

/// Chooses projects or contexts. Names have a [sign]: `+` or `@`.
class TagChoices extends StatelessWidget {
  final String sign;

  /// Tags that other tasks have.
  final Iterable<String> known;
  final Set<String> selected;
  final void Function(Set<String> tags) onChanged;

  const TagChoices({
    super.key,
    required this.sign,
    required this.known,
    required this.selected,
    required this.onChanged,
  });

  Future<void> _add(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _TagDialog(sign),
    );
    if (name != null) onChanged({...selected, name});
  }

  @override
  Widget build(BuildContext context) => _Chips([
    for (final tag in {...known, ...selected}.toList()..sort())
      FilterChip(
        label: Text(tag.substring(1)),
        selected: selected.contains(tag),
        onSelected: (isSelected) => onChanged(
          isSelected ? {...selected, tag} : selected.difference({tag}),
        ),
      ),
    ActionChip(
      avatar: const Icon(Icons.add),
      label: Text(Texts.of(context).newTag),
      onPressed: () => _add(context),
    ),
  ]);
}

class _TagDialog extends StatefulWidget {
  final String sign;

  const _TagDialog(this.sign);

  @override
  State<_TagDialog> createState() => _TagDialogState();
}

class _TagDialogState extends State<_TagDialog> {
  String _name = '';

  /// A name is one word, so spaces are replaced.
  void _save() {
    final name = _name.trim().replaceAll(RegExp(r'\s+'), '-');
    if (name.isNotEmpty) Navigator.pop(context, '${widget.sign}$name');
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return AlertDialog(
      title: Text(widget.sign == '+' ? texts.newProject : texts.newContext),
      content: TextField(
        autofocus: true,
        decoration: InputDecoration(
          labelText: texts.name,
          prefixText: widget.sign,
        ),
        onChanged: (value) => _name = value,
        onEditingComplete: _save,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(texts.add)),
      ],
    );
  }
}
