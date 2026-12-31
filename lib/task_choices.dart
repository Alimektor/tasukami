import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/date_label.dart';
import 'package:tasukami/duration_dialog.dart';
import 'package:tasukami/duration_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/task_edit.dart';
import 'package:tasukami/time_label.dart';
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

Future<TimeField?> _askForTime(
  BuildContext context,
  TimeField? time, {
  String? cancelText,
}) async {
  final picked = await showTimePicker(
    context: context,
    cancelText: cancelText,
    initialTime: time == null
        ? const TimeOfDay(hour: 9, minute: 0)
        : TimeOfDay(hour: time.hour, minute: time.minute),
  );
  return picked == null
      ? null
      : TimeField(hour: picked.hour, minute: picked.minute);
}

/// Chooses a date, and also time if it is the due one.
///
/// Asks for time after every choice of a due date. If the user skips it, only
/// the date changes.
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

  Future<void> _set(BuildContext context, TaskDate? date) async {
    if (isStart) {
      return onChange(
        (task) =>
            date == null ? task.withField('t', null) : task.withStart(date),
      );
    }
    if (date == null) return onChange((task) => task.withDueDate(null));
    final time = await _askForTime(
      context,
      task.time,
      cancelText: Texts.of(context).skip,
    );
    if (!context.mounted) return;
    // One change, so that there is one "Undo".
    onChange((task) {
      final dated = task.withDueDate(date);
      return time == null ? dated : dated.withTime(time);
    });
  }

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
    if (picked == null || !context.mounted) return;
    await _set(context, TaskDate(picked));
  }

  Future<void> _pickTime(BuildContext context, TimeField? time) async {
    final picked = await _askForTime(context, time);
    if (picked != null) onChange((task) => task.withTime(picked));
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
        onSelected: (_) => _set(context, null),
      ),
      for (final MapEntry(key: day, value: name) in quick.entries)
        ChoiceChip(
          label: Text(name),
          selected: day == date,
          onSelected: (_) => _set(context, day),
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
          label: Text(time == null ? texts.time : timeLabel(context, time)),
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

/// Chooses only time of the due date, for several tasks with different dates.
class TimeChoices extends StatelessWidget {
  final ChangeTask onChange;

  const TimeChoices({super.key, required this.onChange});

  static final _usual = [
    for (final hour in [9, 12, 15, 18]) TimeField(hour: hour, minute: 0),
  ];

  void _set(TimeField? time) => onChange((task) => task.withTime(time));

  Future<void> _pick(BuildContext context) async {
    final picked = await _askForTime(context, null);
    if (picked != null) _set(picked);
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return _Chips([
      ActionChip(label: Text(texts.noTime), onPressed: () => _set(null)),
      for (final time in _usual)
        ActionChip(
          label: Text(timeLabel(context, time)),
          onPressed: () => _set(time),
        ),
      ActionChip(label: Text(texts.other), onPressed: () => _pick(context)),
    ]);
  }
}

/// Chooses a priority: one of the usual ones, or another letter in a dialog.
class PriorityChoices extends StatelessWidget {
  final TaskItem task;
  final ChangeTask onChange;

  const PriorityChoices({
    super.key,
    required this.task,
    required this.onChange,
  });

  /// Priorities with their own colors.
  static const _usual = [Priority.A, Priority.B, Priority.C, Priority.D];

  void _set(Priority priority) =>
      onChange((task) => task.copyWith(priority: priority));

  Future<void> _pick(BuildContext context) async {
    final picked = await showDialog<Priority>(
      context: context,
      builder: (context) => _PriorityDialog(
        priorities: [
          for (final priority in Priority.values)
            if (priority != Priority.noPriority && !_usual.contains(priority))
              priority,
        ],
        current: task.priority,
      ),
    );
    if (picked != null) _set(picked);
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final current = task.priority;
    final isOther = current != Priority.noPriority && !_usual.contains(current);
    return _Chips([
      ChoiceChip(
        showCheckmark: false,
        label: Text(texts.none),
        selected: current == Priority.noPriority,
        onSelected: (_) => _set(Priority.noPriority),
      ),
      for (final priority in _usual)
        _PriorityChip(
          priority,
          isSelected: priority == current,
          onSelected: () => _set(priority),
        ),
      if (isOther)
        _PriorityChip(
          current,
          isSelected: true,
          onSelected: () => _pick(context),
        )
      else
        ChoiceChip(
          label: Text(texts.other),
          selected: false,
          onSelected: (_) => _pick(context),
        ),
    ]);
  }
}

class _PriorityChip extends StatelessWidget {
  final Priority priority;
  final bool isSelected;
  final VoidCallback onSelected;

  const _PriorityChip(
    this.priority, {
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => ChoiceChip(
    showCheckmark: false,
    avatar: Icon(
      Icons.flag,
      color: PriorityColors.of(context).colorOf(priority),
    ),
    label: Text(priority.code),
    selected: isSelected,
    onSelected: (_) => onSelected(),
  );
}

/// Closes with the chosen priority.
class _PriorityDialog extends StatelessWidget {
  final List<Priority> priorities;
  final Priority current;

  const _PriorityDialog({required this.priorities, required this.current});

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(texts.priority),
      content: _Chips([
        for (final priority in priorities)
          _PriorityChip(
            priority,
            isSelected: priority == current,
            onSelected: () => Navigator.pop(context, priority),
          ),
      ]),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
      ],
    );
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
    final picked = await DurationDialog.show(
      context,
      title: Texts.of(context).estimate,
      value: current,
    );
    if (picked == null) return;
    onChange((task) => task.withField('est', EstField(picked)));
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final current = task.est?.duration;
    const usual = [
      Duration(minutes: 5),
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
