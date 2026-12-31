import 'dart:convert';

import 'package:tasukami_core/tasukami_core.dart';

/// Changes of a task made with separate controls.
extension TaskEdit on TaskItem {
  /// Replaces the field with this [key]. Without a [value], removes it.
  TaskItem withField(String key, TaskField? value) {
    final index = fields.indexWhere((field) => field.key == key);
    return copyWith(
      fields: [
        for (final (i, field) in fields.indexed)
          if (field.key != key) field else if (i == index) ?value,
        if (index == -1) ?value,
      ],
    );
  }

  /// Adds and removes projects and contexts, which have their signs.
  TaskItem withTags({required Set<String> add, required Set<String> remove}) {
    final added = TaskItem.parse(add.join(' '));
    List<T> change<T>(List<T> tags, List<T> added) {
      final known = {for (final tag in tags) '$tag'};
      return [
        for (final tag in tags)
          if (!remove.contains('$tag')) tag,
        for (final tag in added)
          if (!known.contains('$tag')) tag,
      ];
    }

    return copyWith(
      projects: change(projects, added.projects),
      contexts: change(contexts, added.contexts),
    );
  }

  TaskItem withDueDate(TaskDate? date) => date == null
      // Time without a date means nothing.
      ? withField('due', null).withField('time', null)
      : withDue(date);

  /// Sets time of the due date, which is today if there was none.
  TaskItem withTime(TimeField? time) {
    final task = time == null || due != null
        ? this
        : withDue(TaskDate(DateTime.now()));
    return task.withField('time', time);
  }

  /// Adds everything typed as [text] instead of the current one. It can have
  /// tags, fields and a priority too.
  TaskItem withText(String text) {
    if (text == content.value) return this;
    final typed = TaskItem.parse(text);
    List<T> merge<T>(List<T> old, List<T> added) {
      final known = {for (final tag in old) '$tag'};
      return [
        ...old,
        for (final tag in added)
          if (known.add('$tag')) tag,
      ];
    }

    var task = copyWith(
      content: typed.content,
      projects: merge(projects, typed.projects),
      contexts: merge(contexts, typed.contexts),
      priority: typed.priority == Priority.noPriority ? null : typed.priority,
    );
    for (final field in typed.fields) {
      task = task.withField(field.key, field);
    }
    return task;
  }
}

/// Tasks in [text], one in a line. Empty lines are not tasks.
List<String> linesOf(String text) => [
  for (final line in const LineSplitter().convert(text))
    if (line.trim() case final line when line.isNotEmpty) line,
];

/// Replaces a word that has just been typed in `due:`, `t:` or `time:` with a
/// usual date or time.
///
/// The word is before a space at [cursor]. Returns `null` if there is nothing
/// to replace.
({String text, int cursor})? replaceDateWord(
  String text,
  int cursor, {
  TaskDate? today,
}) {
  if (cursor < 1 || cursor > text.length || text[cursor - 1] != ' ') {
    return null;
  }
  final match = RegExp(r'(?:^|\s)(due|t|time):(\S+)$')
      .firstMatch(text.substring(0, cursor - 1));
  if (match == null) return null;
  final word = match[2]!;
  final value = match[1] == 'time'
      ? parseTimeWord(word)?.value
      : parseDateWord(word, today: today)?.toString();
  if (value == null || value == word) return null;
  final start = cursor - 1 - word.length;
  return (
    text: text.replaceRange(start, cursor - 1, value),
    cursor: start + value.length + 1,
  );
}

/// The project or context that is being typed at [cursor], with its sign.
({String word, int start})? tagAt(String text, int cursor) {
  if (cursor < 0 || cursor > text.length) return null;
  final match = RegExp(r'(?:^|\s)([+@]\S*)$')
      .firstMatch(text.substring(0, cursor));
  if (match == null) return null;
  final word = match[1]!;
  return (word: word, start: cursor - word.length);
}
