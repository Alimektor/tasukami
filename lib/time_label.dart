import 'package:material_ui/material_ui.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Returns [time] for the user in the format from the settings. In the file, it
/// is always "HH:mm".
String timeLabel(BuildContext context, TimeField time) =>
    TimeOfDay(hour: time.hour, minute: time.minute).format(context);
