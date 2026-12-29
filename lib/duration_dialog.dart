import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Asks for time in the format of the field "est:".
class DurationDialog extends StatefulWidget {
  final String title;
  final Duration? value;

  /// The longest time that is allowed.
  final Duration? max;

  const DurationDialog._({required this.title, this.value, this.max});

  static Future<Duration?> show(
    BuildContext context, {
    required String title,
    Duration? value,
    Duration? max,
  }) => showDialog<Duration>(
    context: context,
    builder: (context) =>
        DurationDialog._(title: title, value: value, max: max),
  );

  @override
  State<DurationDialog> createState() => _DurationDialogState();
}

class _DurationDialogState extends State<DurationDialog> {
  late String _text = switch (widget.value) {
    final value? => EstField(value).value,
    null => '',
  };
  bool _isWrong = false;

  void _save() {
    final field = EstField.tryParse(_text.trim());
    final max = widget.max;
    if (field != null && (max == null || field.duration <= max)) {
      return Navigator.pop(context, field.duration);
    }
    setState(() => _isWrong = true);
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextFormField(
        initialValue: _text,
        autofocus: true,
        decoration: InputDecoration(
          labelText: widget.title,
          helperText: texts.estimateHelp,
          errorText: _isWrong ? texts.estimateHelp : null,
        ),
        onChanged: (value) => _text = value,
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
