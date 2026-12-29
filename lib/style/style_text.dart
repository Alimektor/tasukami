import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/messenger.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/style/custom_style.dart';
import 'package:tasukami/style/style_provider.dart';

/// Edits a style as text, so that it can be moved to another device.
class StyleText extends ConsumerStatefulWidget {
  const StyleText({super.key});

  @override
  ConsumerState<StyleText> createState() => _StyleTextState();
}

class _StyleTextState extends ConsumerState<StyleText> {
  late final _text = TextEditingController(text: _current());
  StyleException? _error;

  /// The saved text, or the colors that are used now as an example.
  String _current() {
    final saved = ref.read(settingsProvider).of(AppSettings.styleText);
    if (saved.isNotEmpty) return saved;
    final style = ref.read(customStyleProvider) ?? const CustomStyle();
    return CustomStyle.of([
      for (final (palette, accent) in ref.read(palettesProvider))
        if (style.applyTo(palette) case (final changed, final custom))
          (changed, custom ?? accent),
    ]).source;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final settings = ref.read(settingsProvider.notifier);
    try {
      CustomStyle.parse(_text.text);
    } on StyleException catch (e) {
      return setState(() => _error = e);
    }
    setState(() => _error = null);
    await settings.set(AppSettings.styleText, _text.text);
    await settings.set(AppSettings.styleKind, StyleKind.text);
  }

  Future<void> _reset() async {
    final settings = ref.read(settingsProvider.notifier);
    await settings.set(AppSettings.styleText, '');
    await settings.set(AppSettings.styleKind, StyleKind.catppuccin);
    if (!mounted) return;
    setState(() {
      _error = null;
      _text.text = _current();
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _text.text));
    if (!mounted) return;
    ref.read(messengerProvider).show(Texts.of(context).styleCopied);
  }

  String? _errorLabel(Texts texts) {
    final error = _error;
    if (error == null) return null;
    final StyleException(:line, :kind, :part) = error;
    return texts.styleError(line, switch (kind) {
      StyleErrorKind.syntax => texts.styleSyntax,
      StyleErrorKind.unknownSection => texts.styleUnknownSection(part),
      StyleErrorKind.unknownName => texts.styleUnknownName(
        part,
        StyleColor.values.map((color) => color.name).join(', '),
      ),
      StyleErrorKind.wrongColor => texts.styleWrongColor(part),
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(texts.styleTextHelp),
        TextField(
          controller: _text,
          minLines: 10,
          maxLines: null,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.multiline,
          // Otherwise a phone changes quotes to curly ones.
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          style: const TextStyle(fontFamily: 'monospace'),
          decoration: InputDecoration(
            labelText: texts.styleText,
            errorText: _errorLabel(texts),
            errorMaxLines: 5,
          ),
        ),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton(onPressed: _reset, child: Text(texts.reset)),
            TextButton(onPressed: _copy, child: Text(texts.copy)),
            FilledButton(onPressed: _apply, child: Text(texts.apply)),
          ],
        ),
      ],
    );
  }
}
