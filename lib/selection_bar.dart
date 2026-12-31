import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/shortcuts.dart';
import 'package:tasukami/task_actions.dart';

/// Is shown instead of the search field while tasks are being selected.
class SelectionBar extends StatelessWidget {
  static const _buttons = 9;

  /// The space that the number of tasks always has.
  static const _numberWidth = 40.0;

  const SelectionBar({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    // Buttons are narrower than usual, or there is no space for the number on a
    // phone.
    builder: (context, box) =>
        _Bar(buttonWidth: min(40, (box.maxWidth - _numberWidth) / _buttons)),
  );
}

class _Bar extends ConsumerWidget {
  final double buttonWidth;

  const _Bar({required this.buttonWidth});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final count = ref.watch(selectionProvider)?.entries.length ?? 0;
    final selection = ref.read(selectionProvider.notifier);
    final actions = ref.read(taskActionsProvider);

    Widget button(
      IconData icon,
      String tooltip,
      VoidCallback action, {
      bool needsTasks = true,
    }) => IconButton(
      tooltip: tooltip,
      onPressed: needsTasks && count == 0 ? null : action,
      style: IconButton.styleFrom(
        minimumSize: Size(buttonWidth, 48),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(icon),
    );

    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(16),
      child: Row(
        children: [
          button(
            Icons.close,
            texts.closeSelection,
            selection.close,
            needsTasks: false,
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              label: texts.tasksSelected(count),
              excludeSemantics: true,
              child: Text(
                '$count',
                maxLines: 1,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          button(
            Icons.select_all,
            AppShortcut.selectAll.describe(texts.selectAll),
            selection.toggleAll,
            needsTasks: false,
          ),
          button(Icons.pets, texts.gestureComplete, actions.completeSelected),
          button(Icons.event, texts.dueDate, actions.changeSelectedDates),
          button(Icons.schedule, texts.time, actions.changeSelectedTimes),
          button(
            Icons.flag_outlined,
            texts.priority,
            actions.changeSelectedPriorities,
          ),
          button(
            Icons.timer_outlined,
            texts.estimate,
            actions.changeSelectedEstimates,
          ),
          button(
            Icons.folder_outlined,
            texts.projectsAndContexts,
            actions.changeSelectedTags,
          ),
          button(Icons.delete_outline, texts.delete, actions.deleteSelected),
        ],
      ),
    );
  }
}
