import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_sections.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// What the user typed in the search field, and the filter that is used now.
///
/// If the [query] is not finished yet or is invalid, there is an [error], and
/// the previous [filter] is still used. The [filter] is `null` if nothing is
/// typed.
typedef FilterState = ({String query, TaskFilter? filter, String? error});

final filterProvider = NotifierProvider<FilterNotifier, FilterState>(
  FilterNotifier.new,
);

class FilterNotifier extends Notifier<FilterState> {
  static const _empty = (query: '', filter: null, error: null);
  static const _last = LastFilterPart(SettingsNotifier.lastQuery);

  @override
  FilterState build() {
    final query = _last.restore(ref);
    if (query == null) return _empty;
    try {
      return (query: query, filter: TaskFilter.parse(query), error: null);
    } on FormatException {
      return _empty; // The syntax of filters has changed after an update.
    }
  }

  /// Only a valid [query] is remembered, because others are not used.
  void setQuery(String query) {
    if (query.trim().isEmpty) {
      state = (query: query, filter: null, error: null);
      _last.save(ref, null);
      return;
    }
    try {
      final filter = TaskFilter.parse(query);
      state = (query: query, filter: filter, error: null);
      _last.save(ref, query);
    } on FormatException catch (error) {
      state = (query: query, filter: state.filter, error: error.message);
    }
  }

  /// Changes the order that is used now: in the search field if a filter has
  /// one, or in the settings otherwise. The saved filter does not change.
  void setSorting(TaskSorting sorting) {
    final chosen = ref.read(chosenFilterProvider)?.filter;
    final filter = state.filter ?? TaskFilter.parse('');
    if ((filter.sorting ?? chosen?.sorting) != null) {
      setQuery(filter.queryWith(sorting));
    } else {
      ref.read(settingsProvider.notifier).set(AppSettings.sorting, sorting);
    }
  }
}

/// The chosen filter and the text of the search field together, as with `&`.
/// The order from the search field is more important.
final currentFilterProvider = Provider<TaskFilter?>((ref) {
  final chosen = ref.watch(chosenFilterProvider)?.filter;
  final typed = ref.watch(filterProvider.select((state) => state.filter));
  if (chosen == null || typed == null) return chosen ?? typed;
  final conditions = [
    for (final TaskFilter(:condition) in [chosen, typed])
      if (condition.isNotEmpty)
        condition.contains('|') ? '($condition)' : condition,
  ];
  return TaskFilter.parse(
    TaskFilter.parse(conditions.join(' & '))
        .queryWith(typed.sorting ?? chosen.sorting),
  );
});

/// The order of tasks. The one in the filter is more important than settings.
final sortingProvider = Provider<TaskSorting>(
  (ref) =>
      ref.watch(currentFilterProvider.select((filter) => filter?.sorting)) ??
      ref.watchSetting(AppSettings.sorting),
);

/// The current filter if it has conditions, and not only an order.
final conditionProvider = Provider<TaskFilter?>((ref) {
  final filter = ref.watch(currentFilterProvider);
  return filter == null || filter.condition.isEmpty ? null : filter;
});

/// Tasks that match the current filter, in the order of the file.
///
/// Without a filter, tasks that start later can be hidden.
final visibleTasksProvider = Provider<List<TaskEntry>>((ref) {
  final entries = ref.watch(taskListProvider).value ?? const <TaskEntry>[];
  final filter = ref.watch(conditionProvider);
  if (filter != null) return filter.select(entries);
  final future = ref.watchSetting(AppSettings.futureTasks);
  if (future != FutureTasks.hidden) return entries;
  final started = entries.started().toSet();
  return [
    for (final entry in entries)
      if (started.contains(entry) ||
          entry.task.completion == Completion.completed)
        entry,
  ];
});

/// [visibleTasksProvider] in the chosen order.
///
/// Completed tasks can be hidden, but not from a filter that asks for them.
final sectionsProvider = Provider<List<TaskSection>>((ref) {
  final sections = sectionsOf(
    ref.watch(visibleTasksProvider),
    sorting: ref.watch(sortingProvider),
    hasOverdue:
        ref.watchSetting(AppSettings.overdueTasks) != OverdueTasks.byDate,
    hasFutureLast:
        ref.watchSetting(AppSettings.futureTasks) == FutureTasks.pale,
  );
  final hasDone =
      ref.watchSetting(AppSettings.doneTasks) == DoneTasks.section ||
      ref.watch(_asksForDoneProvider);
  return [
    for (final section in sections)
      if (hasDone || section.title.kind != SectionKind.done) section,
  ];
});

final _asksForDoneProvider = Provider<bool>(
  (ref) => ref.watch(currentFilterProvider)?.usesCompleted ?? false,
);

/// Whether completed tasks are visible in their section, or only their number.
final isDoneOpenProvider = NotifierProvider<DoneOpenNotifier, bool>(
  DoneOpenNotifier.new,
);

class DoneOpenNotifier extends Notifier<bool> {
  // A filter that asks for completed tasks shows them at once.
  @override
  bool build() => ref.watch(_asksForDoneProvider);

  void toggle() => state = !state;
}
