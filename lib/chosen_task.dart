import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// The task that keys act on, or `null`.
final chosenTaskProvider = Provider<TaskEntry?>((ref) {
  final choice = ref.watch(_choiceProvider);
  if (choice == null) return null;
  final shown = ref.watch(shownTasksProvider);
  if (shown.contains(choice.entry)) return choice.entry;
  // It was changed or is hidden now, so the one in its place is chosen.
  return shown.isEmpty ? null : shown[min(choice.index, shown.length - 1)];
});

final _choiceProvider =
    NotifierProvider<ChosenTaskNotifier, ({TaskEntry entry, int index})?>(
      ChosenTaskNotifier.new,
    );

/// Changes [chosenTaskProvider].
final chosenTaskNotifierProvider = _choiceProvider.notifier;

class ChosenTaskNotifier extends Notifier<({TaskEntry entry, int index})?> {
  @override
  ({TaskEntry entry, int index})? build() => null;

  /// Chooses the task after [current], or the previous one if [step] is
  /// negative.
  void move(int step, {required TaskEntry? current}) {
    final shown = ref.read(shownTasksProvider);
    if (shown.isEmpty) return;
    final index = current == null
        ? (step > 0 ? 0 : shown.length - 1)
        : (shown.indexOf(current) + step).clamp(0, shown.length - 1);
    state = (entry: shown[index], index: index);
  }

  void clear() => state = null;
}
