import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/today_tasks.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  final now = DateTime(2026, 1, 5, 12);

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
