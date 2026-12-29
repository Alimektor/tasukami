import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';

/// Asks for a name of a filter and saves it.
///
/// Stays open with the error if saving fails.
class SaveFilterDialog extends StatefulWidget {
  final String name;
  final String query;

  /// Saves the filter. Returns an error message, or `null`.
  final Future<String?> Function(String name) onSave;

  const SaveFilterDialog({
    super.key,
    required this.name,
    required this.query,
    required this.onSave,
  });

  @override
  State<SaveFilterDialog> createState() => _SaveFilterDialogState();
}

class _SaveFilterDialogState extends State<SaveFilterDialog> {
  late String _name = widget.name;
  String? _error;

  Future<void> _save() async {
    final error = await widget.onSave(_name);
    // The user could close the dialog in the meantime.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(Texts.of(context).saveFilter),
      content: TextFormField(
        initialValue: _name,
        autofocus: true,
        decoration: InputDecoration(
          labelText: Texts.of(context).name,
          helperText: Texts.of(context).filterHelp(widget.query),
          helperMaxLines: 5,
          errorText: _error,
          errorMaxLines: 5,
        ),
        onChanged: (value) => _name = value,
        onEditingComplete: _save,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(Texts.of(context).cancel),
        ),
        FilledButton(onPressed: _save, child: Text(Texts.of(context).save)),
      ],
    );
  }
}
