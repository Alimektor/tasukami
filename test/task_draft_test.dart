import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/task_draft.dart';
import 'package:tasukami/task_sections.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  const line = '(A) 2026-01-01 Buy +home food due:2026-01-05 rec:1w';

  test('splits a task into parts', () {
    expect(draftOf(TaskItem.parse(line)), (
      text: 'Buy +home food rec:1w',
      priority: Priority.A,
      due: TaskDate.parse('2026-01-05'),
    ));
  });

  test('removes a priority and a date, and keeps the rest', () {
    final task = TaskItem.parse(line);
    final draft = (
      text: draftOf(task).text,
      priority: Priority.noPriority,
      due: null,
    );
    expect('${applyDraft(task, draft)}', '2026-01-01 Buy +home food rec:1w');
  });

  test('keeps a completed task completed', () {
    final task = TaskItem.parse('x 2026-01-02 2026-01-01 Buy food');
    final draft = (
      text: 'Buy milk',
      priority: Priority.noPriority,
      due: TaskDate.parse('2026-01-05'),
    );
    expect(
      '${applyDraft(task, draft)}',
      'x 2026-01-02 2026-01-01 Buy milk due:2026-01-05',
    );
  });

  test('splits tasks into sections', () {
    final sections = sectionsOf([
      TaskEntry('Someday'),
      TaskEntry('Later due:2026-01-09'),
      TaskEntry('Low due:2026-01-05'),
      TaskEntry('(A) High due:2026-01-05'),
      TaskEntry('Late due:2026-01-04'),
      TaskEntry('x Finished'),
    ], now: DateTime(2026, 1, 5, 12));
    expect(
      {
        for (final (:title, :entries) in sections)
          title: [for (final entry in entries) entry.task.content.value],
      },
      {
        'Overdue': ['Late'],
        'Today': ['High', 'Low'],
        'Upcoming': ['Later'],
        'Anytime': ['Someday'],
        'Done': ['Finished'],
      },
    );
  });
}
