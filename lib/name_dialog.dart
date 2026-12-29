import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';

/// Asks for a name and does something with it.
///
/// Stays open with the error if it fails.
class NameDialog extends StatefulWidget {
  final String title;

  /// The current name.
  final String name;

  /// The text of the main button.
  final String action;
  final String? help;

  /// Returns what the user should know about a name, or `null`.
  final String? Function(String name)? warning;

  /// Returns an error message, or `null`.
  final Future<String?> Function(String name) onSave;

  const NameDialog({
    super.key,
    required this.title,
    required this.name,
    required this.action,
    this.help,
    this.warning,
    required this.onSave,
  });

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late String _name = widget.name;
  String? _error;

  Future<void> _save() async {
    final error = await widget.onSave(_name.trim());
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
    final texts = Texts.of(context);
    final help = [?widget.warning?.call(_name.trim()), ?widget.help].join('\n');
    return AlertDialog(
      title: Text(widget.title),
      content: TextFormField(
        initialValue: _name,
        autofocus: true,
        decoration: InputDecoration(
          labelText: texts.name,
          helperText: help.isEmpty ? null : help,
          helperMaxLines: 5,
          errorText: _error,
          errorMaxLines: 5,
        ),
        onChanged: (value) => setState(() {
          _name = value;
          _error = null;
        }),
        onEditingComplete: _save,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(widget.action)),
      ],
    );
  }
}
