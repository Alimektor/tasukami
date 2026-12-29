import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// A saved filter with the number of tasks that it shows. The number is `null`
/// if it is not needed or the filter has a mistake.
typedef CountedFilter = ({SavedFilter filter, int? count});

/// Saved filters in the order from the settings.
final countedFiltersProvider = Provider.autoDispose<List<CountedFilter>>((ref) {
  final saved = ref.watch(savedFiltersProvider).value ?? const [];
  final order = ref.watchSetting(AppSettings.filterOrder);
  final hasCounts =
      order == FilterOrder.mostTasks ||
      ref.watchSetting(AppSettings.showTagCounts);
  final entries = hasCounts
      ? ref.watch(taskListProvider).value ?? const <TaskEntry>[]
      : const <TaskEntry>[];
  final filters = [
    for (final filter in saved)
      (filter: filter, count: hasCounts ? _count(filter, entries) : null),
  ];
  if (order == FilterOrder.dragging) return filters;
  return filters..sort((a, b) {
    final byCount = order == FilterOrder.mostTasks
        ? (b.count ?? -1).compareTo(a.count ?? -1)
        : 0;
    return byCount != 0
        ? byCount
        : a.filter.name.toLowerCase().compareTo(b.filter.name.toLowerCase());
  });
});

int? _count(SavedFilter filter, List<TaskEntry> entries) {
  try {
    return TaskFilter.parse(filter.query).select(entries).length;
  } on FormatException {
    return null;
  }
}
