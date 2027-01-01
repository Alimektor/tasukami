import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/error_message.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_events.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core_io.dart';

final savedFiltersProvider =
    AsyncNotifierProvider<SavedFiltersNotifier, List<SavedFilter>>(
      SavedFiltersNotifier.new,
      retry: neverRetry,
    );

/// Shared settings and their problems.
typedef SharedState = ({SharedSettings settings, List<String> warnings});

/// What is shared and what can be shared. It is `null` if there is no place for
/// shared settings.
final sharedSettingsProvider = FutureProvider.autoDispose<SharedState?>((
  ref,
) async {
  ref.watch(savedFiltersProvider);
  if (await ref.watch(sharedStoreProvider.future) == null) return null;
  final environment = await ref.watch(environmentProvider.future);
  final warnings = TasukamiConfig.load(environment).warnings;
  return (
    settings: await SharedSettings.inspect(environment),
    warnings: warnings,
  );
}, retry: neverRetry);

/// Changes saved filters.
///
/// Methods return a message for the user if they failed, or `null` otherwise.
class SavedFiltersNotifier extends AsyncNotifier<List<SavedFilter>> {
  @override
  Future<List<SavedFilter>> build() async => (await _open()).filters;

  /// Reads filters again, because another program could change them.
  Future<String?> refresh() => _run((saved) async {});

  Future<String?> save(String name, String query) =>
      _change((saved) => saved.save(name, query));

  bool has(String name) =>
      state.value?.any(
        (filter) => filter.name.toLowerCase() == name.toLowerCase(),
      ) ??
      false;

  Future<String?> rename(SavedFilter filter, String name) =>
      _change((saved) => saved.rename(filter.name, name));

  /// Moves a filter, also in the file.
  Future<String?> move(int from, int to) {
    final filters = state.value ?? const <SavedFilter>[];
    final names = [for (final filter in filters) filter.name];
    names.insert(to, names.removeAt(from));
    return reorder(names);
  }

  /// Puts filters in the order of [names].
  Future<String?> reorder(List<String> names) async {
    final filters = state.value ?? const <SavedFilter>[];
    // At once, so that a dragged filter does not jump back for a moment.
    state = AsyncData([
      for (final name in names)
        ...filters.where((filter) => filter.name == name),
      ...filters.where((filter) => !names.contains(filter.name)),
    ]);
    final error = await _change((saved) => saved.reorder(names));
    if (error != null && ref.mounted) state = AsyncData(filters);
    return error;
  }

  Future<String?> remove(String name) => _change((saved) => saved.remove(name));

  /// Moves filters and other settings to the file for all devices.
  ///
  /// Settings of stats go there too if they were changed on this device, but
  /// never replace shared ones.
  Future<String?> share(SharedSettings settings) => _change((saved) async {
    await settings.share();
    if (await ref.read(sharedStoreProvider.future) case final store?) {
      final shared = StatsSettings.parse(await store.read() ?? '');
      final own = ref.read(settingsProvider);
      Duration? valueOf(DurationSetting setting) =>
          own.isChanged(setting) ? own.of(setting) : null;
      await StatsSettings.save(
        store,
        rate: shared.rate == null ? valueOf(AppSettings.taskRate) : null,
        estimate: shared.estimate == null
            ? valueOf(AppSettings.defaultEstimate)
            : null,
      );
    }
    await saved.refresh();
  });

  /// Changes other settings in the file for all devices, if there is one.
  Future<String?> changeShared(
    Future<void> Function(TaskStore shared) change,
  ) async {
    if (await ref.read(sharedStoreProvider.future) case final store?) {
      return _change((_) => change(store));
    }
    return null;
  }

  /// Shared filters are sent as tasks are.
  Future<String?> _change(Future<void> Function(SavedFilters saved) action) =>
      _run((saved) async {
        await action(saved);
        if (saved.isShared && ref.mounted) {
          ref.read(taskEventsProvider).onChanged?.call();
        }
      });

  Future<SavedFilters> _open() async => SavedFilters.open(
    await ref.read(configStoreProvider.future),
    shared: await ref.read(sharedStoreProvider.future),
  );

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
