import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Returns [date] for the user: "Today", "Tomorrow", "Yesterday" or a date.
String dateLabel(BuildContext context, TaskDate date) =>
    switch (TaskDate(DateTime.now()).daysUntil(date)) {
      0 => Texts.of(context).today,
      1 => Texts.of(context).tomorrow,
      -1 => Texts.of(context).yesterday,
      _ => MaterialLocalizations.of(context).formatMediumDate(date.value),
    };
