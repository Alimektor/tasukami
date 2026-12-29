import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/archive_page.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/name_dialog.dart';
import 'package:tasukami/pins_provider.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_row.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Projects or contexts with numbers of tasks left, in the chosen order.
List<({String tag, int count})> _countTags(
  Iterable<TaskEntry> entries,
  Iterable<Object> Function(TaskItem task) tagsOf,
  TagOrder order,
) {
  final counts = <String, int>{};
  for (final entry in entries.pending) {
    for (final tag in {for (final tag in tagsOf(entry.task)) '$tag'}) {
      counts[tag] = (counts[tag] ?? 0) + 1;
    }
  }
  final tags = [
    for (final MapEntry(key: tag, value: count) in counts.entries)
      (tag: tag, count: count),
  ];
  return tags..sort((a, b) {
    final byCount = order == TagOrder.mostTasks
        ? b.count.compareTo(a.count)
        : 0;
    return byCount != 0
        ? byCount
        : a.tag.toLowerCase().compareTo(b.tag.toLowerCase());
  });
}

/// Saved filters, projects and contexts.
class SideMenu extends ConsumerWidget {
  /// Is called when something is chosen, for example to close the menu.
  final VoidCallback onChosen;

  const SideMenu({super.key, required this.onChosen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final entries = ref.watch(taskListProvider).value ?? const <TaskEntry>[];
    final filters = ref.watch(savedFiltersProvider).value ?? const [];
    final pins = ref.watch(pinsProvider);
    final order = ref.setting(AppSettings.tagOrder);
    final hasCounts = ref.setting(AppSettings.showTagCounts);

    _TileAction pinAction(Pin pin) {
      final actions = ref.read(taskActionsProvider);
      return pins.contains(pin)
          ? (
              icon: Icons.push_pin,
              label: texts.unpin,
              onTap: () => actions.unpin(pin),
            )
          : (
              icon: Icons.push_pin_outlined,
              label: texts.pin,
              onTap: () => actions.pin(pin),
            );
    }

    List<Widget> tags(
      String title,
      IconData icon,
      Iterable<Object> Function(TaskItem task) tagsOf,
    ) {
      final tags = _countTags(entries, tagsOf, order);
      return [
        if (tags.isNotEmpty) _Title(title),
        for (final (:tag, :count) in tags)
          _FilterTile(
            icon: icon,
            name: tag.substring(1),
            pin: Pin(tag),
            count: hasCounts ? count : null,
            onChosen: onChosen,
            actions: [
              pinAction(Pin(tag)),
              (
                icon: Icons.edit_outlined,
                label: texts.rename,
                onTap: () => _renameTag(context, ref, tag),
              ),
            ],
          ),
      ];
    }

    // Tiles need a surface when this is not in a drawer.
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                spacing: 16,
                children: [
                  const Cat(mood: CatMood.awake, size: 40),
                  Text(
                    texts.filters,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            _FilterTile(
              icon: Icons.checklist,
              name: texts.allTasks,
              pin: null,
              onChosen: onChosen,
            ),
            if (filters.isNotEmpty) _Title(texts.savedFilters),
            for (final filter in filters)
              _FilterTile(
                icon: Icons.bookmark_outline,
                name: filter.name,
                pin: Pin.filter(filter.name),
                onChosen: onChosen,
                actions: [
                  pinAction(Pin.filter(filter.name)),
                  (
                    icon: Icons.search,
                    label: texts.editInSearch,
                    onTap: () {
                      ref.read(chosenPinProvider.notifier).choose(null);
                      ref.read(filterProvider.notifier).setQuery(filter.query);
                      onChosen();
                    },
                  ),
                  (
                    icon: Icons.edit_outlined,
                    label: texts.rename,
                    onTap: () => _renameFilter(context, ref, filter),
                  ),
                  (
                    icon: Icons.delete_outline,
                    label: texts.delete,
                    onTap: () =>
                        ref.read(taskActionsProvider).deleteFilter(filter),
                  ),
                ],
              ),
            ...tags(
              texts.projects,
              Icons.folder_outlined,
              (task) => task.projects,
            ),
            ...tags(
              texts.contexts,
              Icons.alternate_email,
              (task) => task.contexts,
            ),
            const Divider(),
            const SyncRow(),
            ListTile(
              dense: true,
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(
                texts.archive,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              onTap: () {
                onChosen();
                ArchivePage.open(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _renameFilter(BuildContext context, WidgetRef ref, SavedFilter filter) {
    final saved = ref.read(savedFiltersProvider.notifier);
    final texts = Texts.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => NameDialog(
        title: texts.rename,
        name: filter.name,
        action: texts.rename,
        warning: (name) =>
            name != filter.name && saved.has(name) ? texts.filterExists : null,
        onSave: (name) async {
          final error = await saved.rename(filter, name);
          if (error == null) {
            final (pin, renamed) = (Pin.filter(filter.name), Pin.filter(name));
            ref.read(pinsProvider.notifier).rename(pin, renamed);
            ref.read(chosenPinProvider.notifier).rename(pin, renamed);
          }
          return error;
        },
      ),
    );
  }

  void _renameTag(BuildContext context, WidgetRef ref, String tag) {
    final texts = Texts.of(context);
    final sign = tag[0];
    final (:projects, :contexts) = ref.read(tagsProvider);
    final known = sign == '+' ? projects : contexts;
    showDialog<void>(
      context: context,
      builder: (context) => NameDialog(
        title: texts.rename,
        name: tag.substring(1),
        action: texts.rename,
        help: texts.renameTagHelp,
        warning: (name) => '$sign$name' != tag && known.contains('$sign$name')
            ? texts.tagExists(name)
            : null,
        onSave: (name) =>
            ref.read(taskActionsProvider).renameTag(tag, '$sign$name'),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final String text;

  const _Title(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

typedef _TileAction = ({IconData icon, String label, VoidCallback onTap});

/// Shows only tasks of [pin], or all tasks without it.
class _FilterTile extends ConsumerWidget {
  final IconData icon;
  final String name;
  final Pin? pin;
  final int? count;
  final VoidCallback onChosen;

  /// What can be done with a long tap.
  final List<_TileAction> actions;

  const _FilterTile({
    required this.icon,
    required this.name,
    required this.pin,
    this.count,
    required this.onChosen,
    this.actions = const [],
  });

  void _openMenu(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (:icon, :label, :onTap) in actions)
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () {
                Navigator.pop(context);
                onTap();
              },
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    // "All tasks" also clears the search field.
    final isSelected =
        ref.watch(chosenFilterProvider)?.pin == pin &&
        (pin != null || ref.watch(filterProvider).query.trim().isEmpty);
    final openMenu = actions.isEmpty ? null : () => _openMenu(context);
    return GestureDetector(
      onSecondaryTap: openMenu,
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        selected: isSelected,
        selectedColor: scheme.onSecondaryContainer,
        selectedTileColor: scheme.secondaryContainer,
        leading: Icon(icon),
        title: Text(name, style: Theme.of(context).textTheme.bodyLarge),
        trailing: count == null
            ? null
            : Text('$count', style: Theme.of(context).textTheme.labelLarge),
        onTap: () {
          ref.read(chosenPinProvider.notifier).choose(pin);
          if (pin == null) ref.read(filterProvider.notifier).setQuery('');
          onChosen();
        },
        onLongPress: openMenu,
      ),
    );
  }
}
