import 'package:tasukami_core/tasukami_core.dart';

/// The text of a task without fields, for a notification.
String reminderTitle(String line) {
  final text = TaskItem.parse(line).content.value;
  return text.isEmpty ? line : text;
}
