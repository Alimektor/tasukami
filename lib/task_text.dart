import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shows the text of a task. Links are shown as names of their sites.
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
    final linkStyle = TextStyle(color: Theme.of(context).colorScheme.primary);
    return Text.rich(
      TextSpan(
        children: [
          for (final (:text, :link) in splitLinks(widget.text))
            link == null
                ? TextSpan(text: text)
                : TextSpan(
                    text: text,
                    style: linkStyle,
                    recognizer: _links[link] ??= TapGestureRecognizer()
                      ..onTap = () => launchUrl(link),
                  ),
        ],
      ),
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
      semanticsLabel: widget.text,
    );
  }
}

/// Splits [text] into usual parts and links with short texts.
List<({String text, Uri? link})> splitLinks(String text) {
  final parts = <({String text, Uri? link})>[];
  var end = 0;
  for (final match in RegExp(r'https?://\S+').allMatches(text)) {
    final link = Uri.tryParse(match[0]!);
    if (link == null || link.host.isEmpty) continue;
    if (match.start > end) {
      parts.add((text: text.substring(end, match.start), link: null));
    }
    parts.add((text: link.host, link: link));
    end = match.end;
  }
  if (end < text.length) parts.add((text: text.substring(end), link: null));
  return parts;
}
