import 'package:tasukami_core/tasukami_core.dart';

/// Orders of tasks in the list.
enum TaskSorting {
  due,
  priority,
  project,
  context,
  alphabetical,
  created,
  start,
  file,
}

enum SectionKind {
  overdue,
  date,
  noDate,
  priority,
  noPriority,

  /// A project or a context.
  tag,
  noProject,
  noContext,

  /// All tasks, for orders without sections.
  all,
  done,
}

/// What tasks of a section have in common. The [value] is a [TaskDate], a
/// [Priority], or a tag with its sign.
typedef SectionTitle = ({SectionKind kind, Object? value});

/// A titled part of the list.
typedef TaskSection = ({SectionTitle title, List<TaskEntry> entries});

/// Splits [entries], which are in the order of the file, into sections.
///
/// Completed tasks are in the last one. A task with several projects or
/// contexts is in each of their sections. Tasks that start later go to the end
/// of their sections if [hasFutureLast] is true.
List<TaskSection> sectionsOf(
  Iterable<TaskEntry> entries, {
  TaskSorting sorting = TaskSorting.due,
  bool hasOverdue = true,
  bool hasFutureLast = false,
  DateTime? now,
}) {
  final pending = _sort(entries.pending, sorting);
  final sections = <SectionTitle, List<TaskEntry>>{};
  void add(SectionKind kind, Object? value, TaskEntry entry) =>
      (sections[(kind: kind, value: value)] ??= []).add(entry);

  final overdue = sorting == TaskSorting.due && hasOverdue
      ? entries.overdue(now: now).toSet()
      : const <TaskEntry>{};
  // Without a value, tasks are always in the last section.
  final last = <TaskEntry>[];
  for (final entry in pending) {
    final task = entry.task;
    void addDate(TaskDate? date) =>
        date == null ? last.add(entry) : add(SectionKind.date, date, entry);
    void addTags(Iterable<Object> tags) {
      if (tags.isEmpty) last.add(entry);
      for (final tag in {for (final tag in tags) '$tag'}) {
        add(SectionKind.tag, tag, entry);
      }
    }

    switch (sorting) {
      case TaskSorting.due when overdue.contains(entry):
        add(SectionKind.overdue, null, entry);
      case TaskSorting.due:
        addDate(task.due?.date);
      case TaskSorting.created:
        addDate(task.creationDate);
      case TaskSorting.start:
        addDate(task.start?.date);
      case TaskSorting.priority when task.priority == Priority.noPriority:
        last.add(entry);
      case TaskSorting.priority:
        add(SectionKind.priority, task.priority, entry);
      case TaskSorting.project:
        addTags(task.projects);
      case TaskSorting.context:
        addTags(task.contexts);
      case TaskSorting.alphabetical || TaskSorting.file:
        add(SectionKind.all, null, entry);
    }
  }
  final lastKind = switch (sorting) {
    TaskSorting.priority => SectionKind.noPriority,
    TaskSorting.project => SectionKind.noProject,
    TaskSorting.context => SectionKind.noContext,
    _ => SectionKind.noDate,
  };

  final titles = sections.keys.toList();
  if (sorting == TaskSorting.project || sorting == TaskSorting.context) {
    // Tasks with several tags have added them in another order.
    titles.sort((a, b) => _compareNames('${a.value}', '${b.value}'));
  }
  List<TaskEntry> order(List<TaskEntry> entries) {
    if (!hasFutureLast) return entries;
    final started = entries.started(now: now).toSet();
    return [
      ...entries.where(started.contains),
      ...entries.where((entry) => !started.contains(entry)),
    ];
  }

  return [
    for (final title in titles)
      (title: title, entries: order(sections[title]!)),
    (title: (kind: lastKind, value: null), entries: order(last)),
    (
      title: (kind: SectionKind.done, value: null),
      entries: entries.completed.sortedByCompletionDate(ascending: false),
    ),
  ].where((section) => section.entries.isNotEmpty).toList();
}

int _compareNames(String a, String b) =>
    a.toLowerCase().compareTo(b.toLowerCase());

// Inside of a section, the most urgent tasks are first.
List<TaskEntry> _sort(Iterable<TaskEntry> entries, TaskSorting sorting) {
  if (sorting == TaskSorting.file) return entries.toList();
  final urgent = entries.sortedByPriority().sortedByDue();
  return switch (sorting) {
    TaskSorting.due || TaskSorting.project || TaskSorting.context => urgent,
    TaskSorting.priority => urgent.sortedByPriority(),
    TaskSorting.alphabetical => urgent.sortedByContent(),
    TaskSorting.created => urgent.sortedByCreationDate(ascending: false),
    TaskSorting.start => urgent.sortedByStart(),
    TaskSorting.file => urgent,
  };
}

extension TodayTasks on Iterable<TaskEntry> {
  /// Whether the user has completed something planned today, and there is
  /// nothing left for today.
  bool isTodayDone({DateTime? now}) {
    final today = TaskDate(now ?? DateTime.now());
    final hasLeft = pending.any((entry) {
      final due = entry.task.due?.date;
      return due != null && today.daysUntil(due) <= 0;
    });
    return !hasLeft &&
        completed.any(
          (entry) =>
              entry.task.due != null && entry.task.completionDate == today,
        );
  }

  /// Tasks whose due date is before today.
  Iterable<TaskEntry> dueBeforeToday({DateTime? now}) {
    final today = TaskDate(now ?? DateTime.now());
    return pending.where((entry) {
      final due = entry.task.due?.date;
      return due != null && today.daysUntil(due) < 0;
    });
  }
}
