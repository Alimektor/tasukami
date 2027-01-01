/// A piece of a task with its look.
typedef MarkdownPart = ({
  String text,
  Uri? link,
  bool isBold,
  bool isItalic,
  bool isStruck,
  bool isCode,
});

/// Signs around words. The first ones are more important, so `**` is not two
/// `*`. A sign inside a word, as in `2*3` or `snake_case`, means nothing.
final _pattern = RegExp(
  r'`(?<code>[^`]+)`'
  r'|\[(?<title>[^\[\]]+)\]\((?<url>https?://[^\s()]+(?:\([^\s()]*\))*)\)'
  r'|(?<link>https?://\S+)'
  r'|(?<![\p{L}\p{N}*])\*\*(?<bold>[^\s*]'
  r'(?:.*?[^\s*])?)\*\*(?![\p{L}\p{N}*])'
  r'|(?<![\p{L}\p{N}*])\*(?<star>[^\s*]'
  r'(?:[^*]*[^\s*])?)\*(?![\p{L}\p{N}*])'
  r'|(?<![\p{L}\p{N}_])_(?<line>[^\s_]'
  r'(?:[^_]*[^\s_])?)_(?![\p{L}\p{N}_])'
  r'|(?<![\p{L}\p{N}~])~~(?<struck>[^\s~]'
  r'(?:.*?[^\s~])?)~~(?![\p{L}\p{N}~])',
  unicode: true,
);

/// Splits the [text] of a task into parts. Only Markdown inside a line is
/// supported, because a task is one line: `**bold**`, `*italic*`, `_italic_`,
/// `~~struck~~`, `` `code` `` and `[title](https://...)`.
///
/// Links without a title are shown as names of their sites.
List<MarkdownPart> parseMarkdown(String text) => _parse(text, (
  text: '',
  link: null,
  isBold: false,
  isItalic: false,
  isStruck: false,
  isCode: false,
));

/// The [text] without signs of Markdown, for example for a notification.
String withoutMarkdown(String text) =>
    parseMarkdown(text).map((part) => part.text).join();

List<MarkdownPart> _parse(String text, MarkdownPart style) {
  MarkdownPart part(
    String text, {
    Uri? link,
    bool isBold = false,
    bool isItalic = false,
    bool isStruck = false,
    bool isCode = false,
  }) => (
    text: text,
    link: link ?? style.link,
    isBold: isBold || style.isBold,
    isItalic: isItalic || style.isItalic,
    isStruck: isStruck || style.isStruck,
    isCode: isCode,
  );

  final parts = <MarkdownPart>[];
  var end = 0;
  for (final match in _pattern.allMatches(text)) {
    String? group(String name) => match.namedGroup(name);
    final List<MarkdownPart> found;
    if (group('code') case final code?) {
      found = [part(code, isCode: true)];
    } else if (group('url') ?? group('link') case final address?) {
      final link = Uri.tryParse(address);
      if (link == null || link.host.isEmpty) continue;
      final title = group('title');
      found = title == null
          ? [part(link.host, link: link)]
          : _parse(title, part('', link: link));
    } else if (group('bold') case final inner?) {
      found = _parse(inner, part('', isBold: true));
    } else if (group('struck') case final inner?) {
      found = _parse(inner, part('', isStruck: true));
    } else {
      final inner = group('star') ?? group('line')!;
      found = _parse(inner, part('', isItalic: true));
    }
    if (match.start > end) parts.add(part(text.substring(end, match.start)));
    parts.addAll(found);
    end = match.end;
  }
  if (end < text.length) parts.add(part(text.substring(end)));
  return parts;
}
