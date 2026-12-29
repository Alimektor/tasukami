import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_store_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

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
