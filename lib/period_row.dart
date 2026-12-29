import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/period.dart';

String periodKindLabel(Texts texts, PeriodKind kind) => switch (kind) {
  PeriodKind.day => texts.day,
  PeriodKind.week => texts.week,
  PeriodKind.month => texts.month,
  PeriodKind.year => texts.year,
};

String periodLabel(BuildContext context, Period period) {
  final formats = MaterialLocalizations.of(context);
  final (start, end) = (period.start.value, period.end.value);
  return switch (period.kind) {
    PeriodKind.day => formats.formatFullDate(start),
    PeriodKind.week =>
      '${formats.formatShortMonthDay(start)} – '
          '${formats.formatShortMonthDay(end)}, ${formats.formatYear(end)}',
    PeriodKind.month => formats.formatMonthYear(start),
    PeriodKind.year => formats.formatYear(start),
  };
}

/// The name of a period with arrows, and a switch of its length.
class PeriodRow extends StatelessWidget {
  final Period period;
  final List<PeriodKind> kinds;

  /// Whether the switch is a menu instead of buttons.
  final bool hasMenu;
  final void Function(PeriodKind kind) onKind;
  final void Function(int step) onMove;
  final VoidCallback onToday;

  const PeriodRow({
    super.key,
    required this.period,
    required this.kinds,
    this.hasMenu = false,
    required this.onKind,
    required this.onMove,
    required this.onToday,
  });

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: texts.previous,
              onPressed: () => onMove(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  periodLabel(context, period),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            IconButton(
              tooltip: texts.next,
              onPressed: () => onMove(1),
              icon: const Icon(Icons.chevron_right),
            ),
            TextButton(onPressed: onToday, child: Text(texts.today)),
            if (hasMenu)
              PopupMenuButton<PeriodKind>(
                tooltip: texts.period,
                initialValue: period.kind,
                onSelected: onKind,
                itemBuilder: (context) => [
                  for (final kind in kinds)
                    PopupMenuItem(
                      value: kind,
                      child: Text(periodKindLabel(texts, kind)),
                    ),
                ],
              ),
          ],
        ),
        if (!hasMenu)
          SegmentedButton<PeriodKind>(
            showSelectedIcon: false,
            segments: [
              for (final kind in kinds)
                ButtonSegment(
                  value: kind,
                  label: Text(periodKindLabel(texts, kind)),
                ),
            ],
            selected: {period.kind},
            onSelectionChanged: (kinds) => onKind(kinds.single),
          ),
      ],
    );
  }
}
