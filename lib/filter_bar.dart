import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/save_filter_dialog.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Searches and filters tasks, and shows saved filters.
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
    showDialog<void>(
      context: context,
      builder: (context) => SaveFilterDialog(
        name: name ?? '',
        query: query,
        onSave: (name) => _saved.save(name, query),
      ),
    );
  }

  Future<void> _delete(SavedFilter filter) async {
    final messenger = ScaffoldMessenger.of(context);
    final texts = Texts.of(context);
    final saved = _saved;
    final error = await saved.remove(filter.name);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(error ?? texts.filterDeleted(filter.name)),
          persist: false,
          action: error != null
              ? null
              : SnackBarAction(
                  label: texts.undo,
                  onPressed: () => saved.save(filter.name, filter.query),
                ),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const ValueKey('filter'),
          controller: _query,
          onChanged: ref.read(filterProvider.notifier).setQuery,
          decoration: InputDecoration(
            isDense: true,
            border: searchBorder,
            prefixIcon: const Icon(Icons.search),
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
        ),
        if (filters.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              spacing: 8,
              children: [
                for (final filter in filters)
                  InputChip(
                    label: Text(filter.name),
                    tooltip: filter.query,
                    selected: filter == current,
                    onSelected: (isSelected) =>
                        _use(isSelected ? filter.query : ''),
                    deleteButtonTooltipMessage: Texts.of(context).deleteFilter,
                    onDeleted: () => _delete(filter),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
