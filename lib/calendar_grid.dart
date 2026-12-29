import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:tasukami/calendar_provider.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Days of a week or a month. Dots are tasks of a day.
class CalendarGrid extends StatelessWidget {
  final Period period;
  final int firstWeekday;
  final TaskDate chosen;
  final Map<TaskDate, DayCount> counts;
  final void Function(TaskDate day) onChosen;

  const CalendarGrid({
    super.key,
    required this.period,
    required this.firstWeekday,
    required this.chosen,
    required this.counts,
    required this.onChosen,
  });

  @override
  Widget build(BuildContext context) {
    final formats = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final first = Period.of(
      PeriodKind.week,
      period.start,
      firstWeekday: firstWeekday,
    ).start;
    final weeks = (first.daysUntil(period.end) + 7) ~/ 7;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      formats.narrowWeekdays[(firstWeekday + i) % 7],
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(child: _buildDay(first.addDays(week * 7 + i))),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildDay(TaskDate day) => period.contains(day)
      ? _Day(
          day: day,
          isChosen: day == chosen,
          count: counts[day] ?? (due: 0, repetitions: 0),
          onTap: () => onChosen(day),
        )
      : const SizedBox(height: 48);
}

class _Day extends StatelessWidget {
  final TaskDate day;
  final bool isChosen;
  final DayCount count;
  final VoidCallback onTap;

  const _Day({
    required this.day,
    required this.isChosen,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final left = TaskDate(DateTime.now()).daysUntil(day);
    final color = isChosen ? scheme.onPrimary : scheme.onSurface;
    final dot = isChosen
        ? scheme.onPrimary
        : left < 0
        ? scheme.error
        : scheme.primary;
    final (:due, :repetitions) = count;
    final date = MaterialLocalizations.of(context).formatFullDate(day.value);
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      selected: isChosen,
      label: '$date, ${Texts.of(context).tasksCount(due + repetitions)}',
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: isChosen ? scheme.primary : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: left == 0 && !isChosen
                ? BorderSide(color: scheme.primary)
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 4,
                children: [
                  Text(
                    '${day.value.day}',
                    style: theme.textTheme.bodyLarge?.copyWith(color: color),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 2,
                    children: [
                      // More of them would not fit.
                      for (var i = 0; i < min(3, due + repetitions); i++)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < due ? dot : null,
                            border: Border.all(color: dot),
                          ),
                        ),
                      if (due + repetitions == 0) const SizedBox(height: 6),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
