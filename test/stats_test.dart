import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami/repetitions.dart';
import 'package:tasukami/stats/stats.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  // Thursday.
  final now = DateTime(2026, 1, 15, 12);

  Stats stats(
    List<String> lines, {
    List<String> archive = const [],
    PeriodKind kind = PeriodKind.week,
    String day = '2026-01-15',
    CountDays days = CountDays.fromToday,
    RepetitionKind repetitions = RepetitionKind.all,
    WorkloadTasks tasks = WorkloadTasks.due,
  }) => Stats.of(
    Period.of(kind, TaskDate.parse(day)),
    entries: [for (final line in lines) TaskEntry(line)],
    archive: [for (final line in archive) TaskEntry(line)],
    options: (
      rate: const Duration(hours: 16),
      estimate: const Duration(hours: 1),
      days: days,
      repetitions: repetitions,
      tasks: tasks,
    ),
    now: now,
  );

  int hours(Stats stats) => stats.total.load.inHours;

  test('counts tasks', () {
    const done = 'x 2026-01-13 Done';
    const lines = [
      'Overdue due:2026-01-01',
      'Due due:2026-01-18',
      'Next due:2026-01-19',
      'Undated',
      'x 2026-01-11 Before',
    ];
    final before = stats([...lines, done]);
    expect((before.done, before.left, before.undated.count), (1, 2, 1));
    final after = stats(lines, archive: [done]);
    expect((after.done, after.left), (1, 2), reason: 'archiving is the same');
    final next = stats(lines, day: '2026-01-20');
    expect((next.done, next.left), (0, 1));
  });

  test('multiplies the rate by days', () {
    int rate(Stats stats) => stats.total.rate.inHours;
    expect(rate(stats([])), 4 * 16, reason: 'from Thursday to Sunday');
    expect(rate(stats([], days: CountDays.wholePeriod)), 7 * 16);
    expect(rate(stats([], day: '2026-01-20')), 7 * 16);
    expect(rate(stats([], day: '2026-02-01', kind: PeriodKind.month)), 28 * 16);
    expect(rate(stats([], kind: PeriodKind.year)), (365 - 14) * 16);
  });

  test('adds up estimates', () {
    final result = stats([
      'A due:2026-01-15 est:1:30',
      'B due:2026-01-16 est:90m',
      'C due:2026-01-10 est:2h',
      'D due:2026-01-17',
      'E est:5h',
    ]);
    expect(result.total.load, const Duration(hours: 6));
    expect(result.bars[3].load, const Duration(hours: 3, minutes: 30));
    expect(result.withoutEstimate, 1);
    expect(result.undated.load, const Duration(hours: 5));
  });

  test('finds days that do not fit', () {
    final full = stats(['A due:2026-01-20 est:16h'], day: '2026-01-20');
    expect(full.overloaded, isEmpty);
    final result = stats([
      'A due:2026-01-20 est:16h',
      'B due:2026-01-20 est:1m',
    ], day: '2026-01-20');
    expect(result.fits, isTrue);
    expect('${result.overloaded.single.period.start}', '2026-01-20');
    expect(result.overloaded.single.excess, const Duration(minutes: 1));
    expect(stats(['A due:2026-01-15 est:65h']).fits, isFalse);
  });

  test('counts repetitions', () {
    const lines = [
      'Strict due:2026-01-15 rec:+1w',
      'Habit due:2026-01-15 rec:1w',
    ];
    Stats month(RepetitionKind kind) =>
        stats(lines, kind: PeriodKind.month, repetitions: kind);
    expect(hours(month(RepetitionKind.all)), 6, reason: '15, 22 and 29');
    expect(month(RepetitionKind.all).hasApproximate, isTrue);
    expect(hours(month(RepetitionKind.strict)), 4);
    expect(month(RepetitionKind.strict).hasApproximate, isFalse);
    expect(hours(month(RepetitionKind.none)), 2);
    expect(month(RepetitionKind.all).left, 2);
  });

  test('can include other tasks', () {
    const lines = [
      'A due:2026-01-15',
      'B est:5h',
      'x 2026-01-15 C est:3h',
      'x 2026-01-12 D est:3h',
    ];
    expect(hours(stats(lines)), 1);
    expect(hours(stats(lines, tasks: WorkloadTasks.everything)), 6);
    expect(
      hours(stats(lines, tasks: WorkloadTasks.completed)),
      4,
      reason: 'Monday has passed',
    );
    expect(
      hours(
        stats(
          lines,
          tasks: WorkloadTasks.completed,
          days: CountDays.wholePeriod,
        ),
      ),
      7,
    );
  });

  test('shows completed tasks in the past', () {
    final result = stats([
      'A due:2026-01-06 est:20h',
      'x 2026-01-07 B est:20h',
    ], day: '2026-01-06');
    expect(result.isPast, isTrue);
    expect((result.done, result.left), (1, 1));
    expect(result.bars[1].load, Duration.zero);
    expect(result.bars[2].load, const Duration(hours: 20));
    expect(result.overloaded, isEmpty);
  });

  test('has a bar for every month of a year', () {
    final result = stats([
      'A due:2026-01-15 est:2h',
      'B due:2026-12-31 est:3h',
    ], kind: PeriodKind.year);
    expect(result.bars, hasLength(12));
    expect(result.bars.first.rate.inHours, 17 * 16);
    expect(result.bars.last.load.inHours, 3);
    expect(result.isEmpty, isFalse);
    expect(stats([]).isEmpty, isTrue);
  });
}
