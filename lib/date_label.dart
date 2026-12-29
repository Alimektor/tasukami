import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Returns [date] for the user: "Today", "Tomorrow", "Yesterday" or a date. The
/// year is shown if it is not the current one.
String dateLabel(BuildContext context, TaskDate date) {
  final texts = Texts.of(context);
  final formats = MaterialLocalizations.of(context);
  final now = DateTime.now();
  return switch (TaskDate(now).daysUntil(date)) {
    0 => texts.today,
    1 => texts.tomorrow,
    -1 => texts.yesterday,
    _ when date.value.year == now.year => formats.formatMediumDate(date.value),
    _ => formats.formatShortDate(date.value),
  };
}
