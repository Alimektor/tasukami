import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/task_choices.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Changes projects and contexts of several tasks. Those that only some of the
/// tasks have stay as they are, unless the user selects them.
class TagsSheet extends ConsumerStatefulWidget {
  final List<TaskItem> tasks;
  final void Function(Set<String> added, Set<String> removed) onSave;

  const TagsSheet({super.key, required this.tasks, required this.onSave});

  @override
  ConsumerState<TagsSheet> createState() => _TagsSheetState();
}

class _TagsSheetState extends ConsumerState<TagsSheet> {
  late final Set<String> _initial = widget.tasks
      .map(
        (task) => {
          for (final tag in task.projects) '$tag',
          for (final tag in task.contexts) '$tag',
        },
      )
      .reduce((all, tags) => all.intersection(tags));
  late Set<String> _selected = _initial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    final (:projects, :contexts) = ref.watch(tagsProvider);
    Widget choices(String sign, List<String> known) {
      bool isOther(String tag) => !tag.startsWith(sign);
      return TagChoices(
        sign: sign,
        known: known,
        selected: _selected.where((tag) => !isOther(tag)).toSet(),
        onChanged: (tags) =>
            setState(() => _selected = {..._selected.where(isOther), ...tags}),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(texts.projects, style: theme.textTheme.labelLarge),
            choices('+', projects),
            const SizedBox(height: 8),
            Text(texts.contexts, style: theme.textTheme.labelLarge),
            choices('@', contexts),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  widget.onSave(
                    _selected.difference(_initial),
                    _initial.difference(_selected),
                  );
                },
                child: Text(texts.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
