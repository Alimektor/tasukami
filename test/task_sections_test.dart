import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/task_sections.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  final now = DateTime(2026, 1, 5, 12);

  Map<String, List<String>> split(
    List<String> lines,
    TaskSorting sorting, {
    bool hasOverdue = true,
    bool hasFutureLast = false,
  }) => {
    for (final (:title, :entries) in sectionsOf(
      lines.map(TaskEntry.new),
      sorting: sorting,
      hasOverdue: hasOverdue,
      hasFutureLast: hasFutureLast,
      now: now,
    ))
      '${title.value ?? title.kind.name}': [
        for (final entry in entries) entry.task.content.value,
      ],
  };

  test('by due date', () {
    const lines = [
      'Someday',
      'Later due:2026-01-09',
      'Evening due:2026-01-05 time:18:00',
      'Low due:2026-01-05',
      '(A) High due:2026-01-05',
      'Morning due:2026-01-05 time:8:00',
      'Late due:2026-01-04',
      'x Finished',
    ];
    expect(split(lines, TaskSorting.due), {
      'overdue': ['Late', 'Morning'],
      '2026-01-05': ['Evening', 'High', 'Low'],
      '2026-01-09': ['Later'],
      'noDate': ['Someday'],
      'done': ['Finished'],
    });
    expect(split(lines, TaskSorting.due, hasOverdue: false).keys, [
      '2026-01-04',
      '2026-01-05',
      '2026-01-09',
      'noDate',
      'done',
    ]);
  });

  test('by hours', () {
    const lines = [
      'None due:2026-01-06',
      'Half due:2026-01-06 time:9:30',
      'Evening due:2026-01-06 time:18:00',
      'Exactly due:2026-01-06 time:09:00',
      'Night due:2026-01-06 time:0:15',
      'x Finished time:10:00',
    ];
    expect(split(lines, TaskSorting.time), {
      '0': ['Night'],
      '9': ['Exactly', 'Half'],
      '18': ['Evening'],
      'noTime': ['None'],
      'done': ['Finished'],
    });
  });

  test('by other values', () {
    const lines = [
      'b +home +Work @a t:2026-01-07',
      '2026-01-02 (B) wrong',
      '(B) 2026-01-02 a +home +home',
      '(A) 2026-01-03 c t:2026-01-06',
      'x Finished +home',
    ];
    expect(split(lines, TaskSorting.priority), {
      '(A)': ['c'],
      '(B)': ['a'],
      'noPriority': ['b', '(B) wrong'],
      'done': ['Finished'],
    });
    expect(split(lines, TaskSorting.project), {
      '+home': ['a', 'b'],
      '+Work': ['b'],
      'noProject': ['c', '(B) wrong'],
      'done': ['Finished'],
    });
    expect(split(lines, TaskSorting.context).keys, ['@a', 'noContext', 'done']);
    expect(split(lines, TaskSorting.created), {
      '2026-01-03': ['c'],
      '2026-01-02': ['a', '(B) wrong'],
      'noDate': ['b'],
      'done': ['Finished'],
    });
    expect(split(lines, TaskSorting.start).keys, [
      '2026-01-06',
      '2026-01-07',
      'noDate',
      'done',
    ]);
    expect(split(lines, TaskSorting.text)['all'], ['(B) wrong', 'a', 'b', 'c']);
    expect(split(lines, TaskSorting.file)['all'], ['b', '(B) wrong', 'a', 'c']);
  });

  test('tasks that start later are the last in their sections', () {
    const lines = [
      '(A) Future t:2026-01-09',
      'Now',
      '(A) Tomorrow t:2026-01-06',
    ];
    expect(split(lines, TaskSorting.due)['noDate']!.last, 'Now');
    expect(split(lines, TaskSorting.due, hasFutureLast: true), {
      'noDate': ['Now', 'Future', 'Tomorrow'],
    });
  });

  test('today is done after its last planned task', () {
    bool isDone(List<String> lines) =>
        lines.map(TaskEntry.new).isTodayDone(now: now);
    const done = 'x 2026-01-05 A due:2026-01-05';
    expect(isDone([done, 'B', 'C due:2026-01-06']), isTrue);
    expect(isDone([done, 'B due:2026-01-05']), isFalse);
    expect(isDone([done, 'B due:2026-01-01']), isFalse);
    expect(isDone(['x 2026-01-05 A', 'B']), isFalse);
    expect(isDone(['x 2026-01-04 A due:2026-01-05', 'B']), isFalse);
  });
}
