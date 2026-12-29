import 'package:material_ui/material_ui.dart';

/// Edits a task as a line in the TODO.txt format, or deletes it.
///
/// Stays open with the text and the error if a change fails.
class EditTaskDialog extends StatefulWidget {
  final String line;

  /// Saves the new line. Returns an error message, or `null`.
  final Future<String?> Function(String line) onSave;

  /// Deletes the task. Returns an error message, or `null`.
  final Future<String?> Function() onDelete;

  const EditTaskDialog({
    super.key,
    required this.line,
    required this.onSave,
    required this.onDelete,
  });

  @override
  State<EditTaskDialog> createState() => _EditTaskDialogState();
}

class _EditTaskDialogState extends State<EditTaskDialog> {
  late String _line = widget.line;
  String? _error;
  bool _isBusy = false;

  Future<void> _run(Future<String?> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    final error = await action();
    // The user could close the dialog in the meantime.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (error == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _error = error;
      _isBusy = false;
    });
  }

  void _save() {
    if (_line == widget.line) {
      Navigator.pop(context);
    } else {
      _run(() => widget.onSave(_line));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit task'),
      content: TextFormField(
        initialValue: _line,
        autofocus: true,
        decoration: InputDecoration(errorText: _error, errorMaxLines: 5),
        onChanged: (value) => _line = value,
        // Unlike onFieldSubmitted, keeps the focus if saving fails.
        onEditingComplete: _save,
      ),
      actions: [
        TextButton(
          onPressed: _isBusy ? null : () => _run(widget.onDelete),
          child: const Text('Delete'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isBusy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
