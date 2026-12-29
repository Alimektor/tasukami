import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

/// Changes paths in config.toml.
class FilesSettings extends ConsumerStatefulWidget {
  const FilesSettings({super.key});

  @override
  ConsumerState<FilesSettings> createState() => _FilesSettingsState();
}

class _FilesSettingsState extends ConsumerState<FilesSettings> {
  final _todo = TextEditingController();
  final _done = TextEditingController();
  String? _error;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    // An invalid config is fixed in an editor, so the fields stay empty.
    ref.listenManual(filesProvider, fireImmediately: true, (_, files) {
      if (files.value case final files?) {
        _todo.text = files.todo;
        _done.text = files.done;
      }
      final error = files.error;
      _error = error == null ? null : messageOf(error);
    });
  }

  @override
  void dispose() {
    _todo.dispose();
    _done.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    final messenger = ScaffoldMessenger.of(context);
    final texts = Texts.of(context);
    String? error;
    try {
      await TasukamiConfig.saveFiles(
        await ref.read(environmentProvider.future),
        todoFile: _todo.text,
        doneFile: _done.text,
      );
      ref.invalidate(filesProvider);
    } catch (failure) {
      error = messageOf(failure);
    }
    if (!mounted) return;
    setState(() {
      _error = error;
      _isBusy = false;
    });
    if (error == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(texts.filesChanged)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        TextField(
          key: const ValueKey('todo file'),
          controller: _todo,
          decoration: InputDecoration(labelText: Texts.of(context).tasksFile),
        ),
        TextField(
          key: const ValueKey('done file'),
          controller: _done,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: Texts.of(context).doneFile,
            helperText: Texts.of(context).filesHelp,
            helperMaxLines: 3,
            errorText: _error,
            errorMaxLines: 5,
          ),
        ),
        FilledButton(
          onPressed: _isBusy ? null : _save,
          child: Text(Texts.of(context).useFiles),
        ),
      ],
    );
  }
}
