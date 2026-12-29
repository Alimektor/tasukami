import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/calendar_provider.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/held_tasks.dart';
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_sections.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Selected tasks. [previous] is the selection before "Select All".
typedef Selection = ({Set<TaskEntry> entries, Set<TaskEntry>? previous});

/// Is `null` if tasks are not being selected.
final selectionProvider = NotifierProvider<SelectionNotifier, Selection?>(
  SelectionNotifier.new,
);

/// Tasks that the user can see now, in their order. A task with several
/// projects is here once.
final shownTasksProvider = Provider<List<TaskEntry>>((ref) {
  if (ref.watch(homeTabProvider) == HomeTab.calendar) {
    final (:due, repetitions: _, :starts) = ref.watch(dayScheduleProvider);
    return [...due, ...starts];
  }
  final isDoneOpen = ref.watch(isDoneOpenProvider);
  return {
    for (final (:title, :entries) in ref.watch(shownSectionsProvider))
      if (title.kind != SectionKind.done || isDoneOpen) ...entries,
  }.toList();
});

class SelectionNotifier extends Notifier<Selection?> {
  /// The task from which a range starts.
  TaskEntry? _anchor;

  @override
  Selection? build() {
    ref.listen(homeTabProvider, (_, _) => close());
    ref.listen(taskListProvider, (_, tasks) {
      final known = tasks.value?.toSet();
      if (state case final selection? when known != null) {
        state = (
          entries: selection.entries.intersection(known),
          previous: selection.previous?.intersection(known),
        );
      }
    });
    return null;
  }

  void start(TaskEntry entry) {
    _anchor = entry;
    state = (entries: {...?state?.entries, entry}, previous: null);
  }

  void toggle(TaskEntry entry) {
    final entries = {...?state?.entries};
    if (!entries.remove(entry)) entries.add(entry);
    _anchor = entry;
    state = (entries: entries, previous: null);
  }

  /// Selects all visible tasks from the last selected one to [entry].
  void extendTo(TaskEntry entry) {
    final shown = ref.read(shownTasksProvider);
    final from = shown.indexWhere((other) => other == _anchor);
    final to = shown.indexOf(entry);
    if (from == -1 || to == -1) return start(entry);
    final range = from < to
        ? shown.sublist(from, to + 1)
        : shown.sublist(to, from + 1);
    state = (entries: {...?state?.entries, ...range}, previous: null);
  }

  /// Selects all visible tasks. The second time returns the selection that was
  /// before.
  void toggleAll() {
    final current = state?.entries ?? const {};
    final shown = ref.read(shownTasksProvider).toSet();
    if (state?.previous case final previous? when current.containsAll(shown)) {
      state = (entries: previous, previous: null);
    } else {
      state = (entries: {...current, ...shown}, previous: current);
    }
  }

  void close() => state = null;
}
