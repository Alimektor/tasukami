import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/duration_label.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/period.dart';
import 'package:tasukami/period_row.dart';
import 'package:tasukami/stats/stats.dart';

/// Bars of [loads] with a dashed line for the rate. The part of a bar above the
/// line has another color.
class LoadChart extends StatelessWidget {
  static const _height = 160.0;

  final List<Load> loads;

  /// Whether time is compared with the rate.
  final bool hasRate;
  final void Function(Period period)? onTap;

  const LoadChart({
    super.key,
    required this.loads,
    required this.hasRate,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final longest = loads.fold(
      const Duration(hours: 1),
      (longest, load) => [
        longest,
        load.load,
        if (hasRate) load.rate,
      ].reduce((a, b) => a > b ? a : b),
    );
    double heightOf(Duration time) =>
        _height * time.inMinutes / longest.inMinutes;
    final isNarrow = loads.length > 12;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, load) in loads.indexed)
          Expanded(
            child: _tooltip(
              context,
              load,
              Column(
                children: [
                  SizedBox(
                    height: 20,
                    child: hasRate && !isNarrow && load.excess > Duration.zero
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '+${durationLabel(texts, load.excess)}',
                              style: small,
                            ),
                          )
                        : null,
                  ),
                  CustomPaint(
                    size: const Size(double.infinity, _height),
                    painter: _BarPainter(
                      height: heightOf(load.load),
                      limit: hasRate && load.rate > Duration.zero
                          ? heightOf(load.rate)
                          : null,
                      color: theme.colorScheme.tertiary,
                      excess: theme.colorScheme.error,
                      line: theme.colorScheme.onSurfaceVariant,
                      axis: theme.colorScheme.outlineVariant,
                    ),
                  ),
                  SizedBox(
                    height: 20,
                    child: isNarrow && index % 7 != 0
                        ? null
                        : OverflowBox(
                            maxWidth: 40,
                            child: Text(
                              _name(load.period),
                              textAlign: TextAlign.center,
                              style: small,
                              textScaler: TextScaler.noScaling,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _name(Period period) {
    final date = period.start.value;
    if (period.kind == PeriodKind.month) return DateFormat.MMM().format(date);
    return loads.length > 7 ? '${date.day}' : DateFormat.E().format(date);
  }

  Widget _tooltip(BuildContext context, Load load, Widget child) {
    final texts = Texts.of(context);
    final time = durationLabel(texts, load.load);
    final label = hasRate && load.rate > Duration.zero
        ? texts.loadOfRate(time, durationLabel(texts, load.rate))
        : time;
    final message = '${periodLabel(context, load.period)}: $label';
    final onTap = this.onTap;
    void open() => onTap!(load.period);
    return Semantics(
      label: message,
      button: onTap != null,
      excludeSemantics: true,
      onTap: onTap == null ? null : open,
      child: Tooltip(
        message: message,
        excludeFromSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap == null ? null : open,
          child: child,
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  final double height;

  /// The height of the rate, or `null`.
  final double? limit;
  final Color color;
  final Color excess;
  final Color line;
  final Color axis;

  const _BarPainter({
    required this.height,
    required this.limit,
    required this.color,
    required this.excess,
    required this.line,
    required this.axis,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height;
    final width = min(24.0, size.width - 2);
    final left = (size.width - width) / 2;
    final limit = this.limit;
    void bar(double from, double to, Color color, {required bool isTop}) {
      if (to <= from) return;
      final radius = Radius.circular(isTop ? min(4, width / 2) : 0);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(left, bottom - to, left + width, bottom - from),
          topLeft: radius,
          topRight: radius,
        ),
        Paint()..color = color,
      );
    }

    final isOver = limit != null && height > limit;
    // Even a small load is visible.
    final top = height > 0 ? max(height, 2.0) : 0.0;
    bar(0, isOver ? limit - 1 : top, color, isTop: !isOver);
    if (isOver) bar(limit + 1, max(top, limit + 3), excess, isTop: true);
    canvas.drawLine(
      Offset(0, bottom),
      Offset(size.width, bottom),
      Paint()..color = axis,
    );
    if (limit == null) return;
    final dash = Paint()
      ..color = line
      ..strokeWidth = 1.5;
    final y = bottom - limit;
    // Dashes of neighbors make one line, so their number is whole.
    final step = size.width / max(1, (size.width / 10).round());
    for (var x = 0.0; x < size.width - 0.1; x += step) {
      canvas.drawLine(Offset(x, y), Offset(x + step * 0.6, y), dash);
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      height != old.height ||
      limit != old.limit ||
      color != old.color ||
      excess != old.excess ||
      line != old.line ||
      axis != old.axis;
}
