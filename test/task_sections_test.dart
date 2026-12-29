import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/task_sections.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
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
