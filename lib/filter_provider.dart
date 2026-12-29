import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_sections.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// What the user typed, and the filter that is used now.
///
/// If the [query] is not finished yet or is invalid, there is an [error], and
/// the previous [filter] is still used. The [filter] is `null` if all tasks
/// are shown, including completed ones.
typedef FilterState = ({String query, TaskFilter? filter, String? error});

final filterProvider = NotifierProvider<FilterNotifier, FilterState>(
  FilterNotifier.new,
);

class FilterNotifier extends Notifier<FilterState> {
  @override
  FilterState build() => (query: '', filter: null, error: null);

  void setQuery(String query) {
    if (query.trim().isEmpty) {
      state = (query: query, filter: null, error: null);
      return;
    }
    try {
      final filter = TaskFilter.parse(query);
      state = (query: query, filter: filter, error: null);
    } on FormatException catch (error) {
      state = (query: query, filter: state.filter, error: error.message);
    }
  }

  /// Changes the order that is used now: in the filter if it has one, or in
  /// the settings otherwise.
  void setSorting(TaskSorting sorting) {
    if (state.filter case final filter? when filter.sorting != null) {
      setQuery(filter.queryWith(sorting));
    } else {
      ref.read(settingsProvider.notifier).set(AppSettings.sorting, sorting);
    }
  }
}

/// The order of tasks. The one in the filter is more important than settings.
final sortingProvider = Provider<TaskSorting>(
  (ref) =>
      ref.watch(filterProvider.select((state) => state.filter?.sorting)) ??
      ref.watchSetting(AppSettings.sorting),
);

/// The current filter if it has conditions, and not only an order.
final conditionProvider = Provider<TaskFilter?>((ref) {
  final filter = ref.watch(filterProvider.select((state) => state.filter));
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
  (ref) => ref.watch(filterProvider).filter?.usesCompleted ?? false,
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

final savedFiltersProvider =
    AsyncNotifierProvider<SavedFiltersNotifier, List<SavedFilter>>(
      SavedFiltersNotifier.new,
      retry: neverRetry,
    );

/// Changes saved filters.
///
/// Methods return a message for the user if they failed, or `null` otherwise.
class SavedFiltersNotifier extends AsyncNotifier<List<SavedFilter>> {
  @override
  Future<List<SavedFilter>> build() async => (await _open()).filters;

  /// Reads filters again, because another program could change them.
  Future<String?> refresh() => _run((saved) async {});

  Future<String?> save(String name, String query) =>
      _run((saved) => saved.save(name, query));

  bool has(String name) =>
      state.value?.any(
        (filter) => filter.name.toLowerCase() == name.toLowerCase(),
      ) ??
      false;

  Future<String?> rename(SavedFilter filter, String name) =>
      _run((saved) async {
        if (name == filter.name) return;
        // The new one is first, so the filter is not lost if saving fails.
        await saved.save(name, filter.query);
        if (name.toLowerCase() != filter.name.toLowerCase()) {
          await saved.remove(filter.name);
        }
      });

  Future<String?> remove(String name) => _run((saved) => saved.remove(name));

  Future<SavedFilters> _open() async =>
      SavedFilters.open(await ref.read(configStoreProvider.future));

  // The file is small, so it is simply opened every time.
  Future<String?> _run(Future<void> Function(SavedFilters saved) action) async {
    try {
      final saved = await _open();
      await action(saved);
      if (ref.mounted) state = AsyncData(saved.filters);
      return null;
    } catch (error) {
      return messageOf(error);
    }
  }
}
