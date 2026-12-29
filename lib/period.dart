import 'package:tasukami_core/tasukami_core.dart';

enum PeriodKind { day, week, month, year }

/// Days from [start] to [end], both included.
class Period {
  final PeriodKind kind;
  final TaskDate start;
  final TaskDate end;

  const Period._(this.kind, this.start, this.end);

  /// The period with [day]. A week starts on [firstWeekday], which is a number
  /// like [DateTime.monday].
  factory Period.of(
    PeriodKind kind,
    TaskDate day, {
    int firstWeekday = DateTime.monday,
  }) {
    final DateTime(:year, :month, :weekday) = day.value;
    switch (kind) {
      case PeriodKind.day:
        return Period._(kind, day, day);
      case PeriodKind.week:
        final start = day.addDays(-((weekday - firstWeekday) % 7));
        return Period._(kind, start, start.addDays(6));
      case PeriodKind.month:
        return Period._(
          kind,
          TaskDate(DateTime(year, month)),
          TaskDate(DateTime(year, month + 1, 0)),
        );
      case PeriodKind.year:
        return Period._(
          kind,
          TaskDate(DateTime(year)),
          TaskDate(DateTime(year, 12, 31)),
        );
    }
  }

  int get length => start.daysUntil(end) + 1;

  Iterable<TaskDate> get days =>
      Iterable.generate(length, (index) => start.addDays(index));

  bool contains(TaskDate day) =>
      start.daysUntil(day) >= 0 && day.daysUntil(end) >= 0;

  /// A day of the next period, or of the previous one if [step] is negative.
  TaskDate dayOf(int step) => step > 0 ? end.addDays(1) : start.addDays(-1);
}

/// Returns the first day of a week in [country], as in CLDR.
int firstWeekdayOf(String? country) {
  const sunday =
      'AG AS BD BR BS BT BW BZ CA CO DM DO ET GT GU HK HN ID IL IN JM JP KE KH '
      'KR LA MH MM MO MT MX MZ NI NP PA PE PH PK PR PT PY SA SG SV TH TT TW UM '
      'US VE VI WS YE ZA ZW';
  const saturday = 'AF BH DJ DZ EG IQ IR JO KW LY OM QA SD SY';
  if (sunday.split(' ').contains(country)) return DateTime.sunday;
  if (saturday.split(' ').contains(country)) return DateTime.saturday;
  return DateTime.monday;
}
