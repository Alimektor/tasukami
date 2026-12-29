import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/setting.dart';

/// Changes a [LineSetting]. Below the field there is the whole text.
class LineDialog extends StatefulWidget {
  final LineSetting setting;
  final String value;

  const LineDialog._({required this.setting, required this.value});

  static Future<String?> show(
    BuildContext context, {
    required LineSetting setting,
    required String value,
  }) => showDialog<String>(
    context: context,
    builder: (context) => LineDialog._(setting: setting, value: value),
  );

  @override
  State<LineDialog> createState() => _LineDialogState();
}

class _LineDialogState extends State<LineDialog> {
  late String _text = widget.value;

  void _save() => Navigator.pop(context, _text);

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final setting = widget.setting;
    return AlertDialog(
      title: Text(setting.title(texts)),
      content: TextFormField(
        initialValue: _text,
        autofocus: true,
        decoration: InputDecoration(
          hintText: setting.defaultValue,
          helperText: setting.labelOf(
            setting.decode(_text) ?? setting.defaultValue,
            texts,
          ),
          helperMaxLines: 3,
        ),
        onChanged: (value) => setState(() => _text = value),
        onEditingComplete: _save,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(texts.save)),
      ],
    );
  }
}
