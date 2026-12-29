import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/style/custom_style.dart';

/// Chooses a color with sliders or as text.
class ColorDialog extends StatefulWidget {
  final String title;
  final Color color;

  const ColorDialog._(this.title, this.color);

  static Future<Color?> show(BuildContext context, String title, Color color) =>
      showDialog<Color>(
        context: context,
        builder: (context) => ColorDialog._(title, color),
      );

  @override
  State<ColorDialog> createState() => _ColorDialogState();
}

class _ColorDialogState extends State<ColorDialog> {
  late HSVColor _color = HSVColor.fromColor(widget.color);
  late final _text = TextEditingController(text: formatColor(widget.color));
  bool _isWrong = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _onSlider(HSVColor color) => setState(() {
    _color = color;
    _text.text = formatColor(color.toColor());
    _isWrong = false;
  });

  void _onText(String text) => setState(() {
    final color = parseColor(text);
    _isWrong = color == null;
    if (color != null) _color = HSVColor.fromColor(color);
  });

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    Widget slider(
      String name,
      double value,
      HSVColor Function(double value) change, {
      double max = 1,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name),
        Semantics(
          label: name,
          child: Slider(
            value: value,
            max: max,
            onChanged: (value) => _onSlider(change(value)),
          ),
        ),
      ],
    );
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        spacing: 8,
        children: [
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: _color.toColor(),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextField(
            controller: _text,
            decoration: InputDecoration(
              labelText: texts.colorCode,
              errorText: _isWrong ? texts.colorCodeHelp : null,
            ),
            onChanged: _onText,
          ),
          slider(texts.hue, _color.hue, _color.withHue, max: 360),
          slider(texts.saturation, _color.saturation, _color.withSaturation),
          slider(texts.brightness, _color.value, _color.withValue),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: _isWrong
              ? null
              : () => Navigator.pop(context, _color.toColor()),
          child: Text(texts.choose),
        ),
      ],
    );
  }
}
