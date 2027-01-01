import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/task_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shows the text of a task with Markdown, see [parseMarkdown].
class TaskText extends StatefulWidget {
  final String text;
  final TextStyle? style;

  /// Without it, the whole text is shown.
  final int? maxLines;

  const TaskText(this.text, {super.key, this.style, this.maxLines});

  @override
  State<TaskText> createState() => _TaskTextState();
}

class _TaskTextState extends State<TaskText> {
  final Map<Uri, TapGestureRecognizer> _links = {};

  @override
  void dispose() {
    for (final link in _links.values) {
      link.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final parts = parseMarkdown(widget.text);
    return Text.rich(
      TextSpan(
        children: [
          for (final part in parts)
            TextSpan(
              text: part.text,
              style: TextStyle(
                color: part.link == null ? null : scheme.primary,
                fontWeight: part.isBold ? FontWeight.bold : null,
                fontStyle: part.isItalic ? FontStyle.italic : null,
                fontFamily: part.isCode ? 'monospace' : null,
                backgroundColor: part.isCode
                    ? scheme.surfaceContainerHighest
                    : null,
                // Otherwise the line of a completed task stays.
                decoration: part.isStruck ? TextDecoration.lineThrough : null,
              ),
              recognizer: switch (part.link) {
                final link? =>
                  _links[link] ??= TapGestureRecognizer()
                    ..onTap = () => launchUrl(link),
                null => null,
              },
            ),
        ],
      ),
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
      semanticsLabel: parts.map((part) => part.text).join(),
    );
  }
}
