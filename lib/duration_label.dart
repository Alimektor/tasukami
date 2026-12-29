import 'package:tasukami/l10n/texts.dart';

/// Returns [duration] for the user: "1 h 30 min".
String durationLabel(Texts texts, Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes % 60;
  return [
    if (hours > 0) texts.hours(hours),
    if (minutes > 0 || hours == 0) texts.minutes(minutes),
  ].join(' ');
}
