import 'package:material_ui/material_ui.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Returns [date] for the user: "Today", "Tomorrow", "Yesterday" or a date.
String dateLabel(BuildContext context, TaskDate date) =>
    switch (TaskDate(DateTime.now()).daysUntil(date)) {
      0 => 'Today',
      1 => 'Tomorrow',
      -1 => 'Yesterday',
      _ => MaterialLocalizations.of(context).formatMediumDate(date.value),
    };
