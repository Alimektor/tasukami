import 'package:tasukami/task_markdown.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// The text of a task without fields and signs of Markdown, for a notification.
String reminderTitle(String line) {
  final text = TaskItem.parse(line).content.value;
  return text.isEmpty ? line : withoutMarkdown(text);
}
