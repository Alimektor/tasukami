import 'package:flutter_test/flutter_test.dart';
import 'package:tasukami/repetitions.dart';
import 'package:tasukami_core/tasukami_core.dart';

void main() {
  final now = DateTime(2026, 1, 15, 12);

  List<String> dates(
    String line, {
    String from = '2026-01-01',
    String to = '2026-02-28',
    RepetitionKind kind = RepetitionKind.all,
  }) => [
    for (final date in TaskItem.parse(line).repetitions(
      from: TaskDate.parse(from),
      to: TaskDate.parse(to),
      kind: kind,
      now: now,
    ))
      '$date'.substring(5),
  ];

  test('returns dates in the period', () {
    expect(dates('A due:2026-01-20 rec:+2w'), ['02-03', '02-17']);
    expect(dates('A due:2026-01-20 rec:2w'), ['02-03', '02-17']);
    expect(dates('A due:2026-01-20 rec:+2w', from: '2026-02-04'), ['02-17']);
    expect(dates('A due:2026-01-20 rec:+2w', to: '2026-02-03'), [
      '02-03',
    ], reason: 'the last day is included');
  });

  test('has no dates in the past', () {
    expect(dates('A due:2026-01-01 rec:+1w', to: '2026-01-31'), [
      '01-15',
      '01-22',
      '01-29',
    ]);
    expect(dates('A due:2026-01-01 rec:1w', to: '2026-01-31'), [
      '01-22',
      '01-29',
    ], reason: 'it is completed today');
  });

  test('knows the last day of a month', () {
    expect(dates('A due:2026-01-31 rec:+1m', to: '2026-03-31'), [
      '02-28',
      '03-28',
    ]);
  });

  test('returns nothing without a repetition', () {
    for (final line in [
      'A due:2026-01-20',
      'A rec:1w',
      'x A due:2026-01-20 rec:1w',
    ]) {
      expect(dates(line), isEmpty, reason: line);
    }
  });

  test('can skip approximate dates', () {
    const strict = RepetitionKind.strict;
    expect(dates('A due:2026-01-20 rec:1m', kind: strict), isEmpty);
    expect(dates('A due:2026-01-20 rec:+1m', kind: strict), ['02-20']);
    expect(
      dates('A due:2026-01-20 rec:+1m', kind: RepetitionKind.none),
      isEmpty,
    );
  });
}
