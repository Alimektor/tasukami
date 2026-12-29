import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/name_dialog.dart';
import 'package:tasukami/shortcuts.dart';

/// Searches and filters tasks, and saves filters.
class FilterBar extends ConsumerStatefulWidget {
  const FilterBar({super.key});

  @override
  ConsumerState<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends ConsumerState<FilterBar> {
  final _query = TextEditingController();

  SavedFiltersNotifier get _saved => ref.read(savedFiltersProvider.notifier);

  @override
  void initState() {
    super.initState();
    // The filter can also be changed outside of this field.
    ref.listenManual(filterProvider, (_, state) {
      if (_query.text != state.query) _query.text = state.query;
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _use(String query) => ref.read(filterProvider.notifier).setQuery(query);

  void _save(String? name) {
    final query = _query.text;
    final texts = Texts.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => NameDialog(
        title: texts.saveFilter,
        name: name ?? '',
        action: texts.save,
        help: query,
        warning: (name) => _saved.has(name) ? texts.filterExists : null,
        onSave: (name) => _saved.save(name, query),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (:query, filter: _, :error) = ref.watch(filterProvider);
    final filters = ref.watch(savedFiltersProvider).value ?? const [];
    final isEmpty = query.trim().isEmpty;
    final current = filters
        .where((filter) => filter.query == query.trim())
        .firstOrNull;

    return TextField(
      key: const ValueKey('filter'),
      controller: _query,
      focusNode: ref.watch(searchFocusProvider),
      onChanged: ref.read(filterProvider.notifier).setQuery,
      // Otherwise, on a phone the field keeps focus, and the keyboard opens again
      // when another page is closed. Focus returns to the shortcuts.
      onTapOutside: (_) => ref
          .read(searchFocusProvider)
          .unfocus(disposition: UnfocusDisposition.previouslyFocusedChild),
      decoration: InputDecoration(
        isDense: true,
        border: searchBorder,
        prefixIcon: Tooltip(
          message: AppShortcut.search.describe(Texts.of(context).search),
          child: const Icon(Icons.search),
        ),
        hintText: Texts.of(context).filterHint,
        errorText: error,
        suffixIcon: isEmpty
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: Texts.of(context).saveFilter,
                    onPressed: error == null
                        ? () => _save(current?.name)
                        : null,
                    icon: const Icon(Icons.bookmark_add_outlined),
                  ),
                  IconButton(
                    tooltip: Texts.of(context).clearFilter,
                    onPressed: () => _use(''),
                    icon: const Icon(Icons.clear),
                  ),
                ],
              ),
      ),
    );
  }
}
