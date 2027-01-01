import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/archive_page.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/counted_filters.dart';
import 'package:tasukami/day_plan_page.dart';
import 'package:tasukami/draggable_sliver.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/name_dialog.dart';
import 'package:tasukami/pins_provider.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/sync_row.dart';
import 'package:tasukami/tag_order.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Projects or contexts with numbers of tasks left, in the chosen order. New
/// ones are after those in the order of dragging, [dragged].
List<({String tag, int count})> _countTags(
  Iterable<TaskEntry> entries,
  Iterable<Object> Function(TaskItem task) tagsOf,
  TagOrder order,
  List<String> dragged,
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
    int place(String tag) {
      final index = dragged.indexOf(tag);
      return index == -1 ? dragged.length : index;
    }

    final result = switch (order) {
      TagOrder.dragging => place(a.tag).compareTo(place(b.tag)),
      TagOrder.alphabetical => 0,
      TagOrder.mostTasks => b.count.compareTo(a.count),
    };
    return result != 0
        ? result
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
    final filters = ref.watch(countedFiltersProvider);
    final canDrag =
        ref.setting(AppSettings.filterOrder) == FilterOrder.dragging;
    final pins = ref.watch(pinsProvider);
    final order = ref.setting(AppSettings.tagOrder);
    final dragged = ref.watch(tagOrderProvider);
    final hasCounts = ref.setting(AppSettings.showTagCounts);

    _TileAction pinAction(Pin pin) {
      final actions = ref.read(taskActionsProvider);
      return pins.any(pin.isSame)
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

    List<_TileAction> tagActions(String tag) => [
      pinAction(Pin(tag)),
      (
        icon: Icons.edit_outlined,
        label: texts.rename,
        onTap: () => _renameTag(context, ref, tag),
      ),
    ];

    // The title and the list, which can be dragged.
    List<Widget> tags(
      String title,
      IconData icon,
      Iterable<Object> Function(TaskItem task) tagsOf,
    ) {
      final tags = _countTags(entries, tagsOf, order, dragged);
      if (tags.isEmpty) return const [];
      final isDraggable = order == TagOrder.dragging;
      Widget tile(BuildContext context, int index) {
        final (:tag, :count) = tags[index];
        return _FilterTile(
          key: ValueKey(tag),
          icon: icon,
          name: tag.substring(1),
          pin: Pin(tag),
          count: hasCounts ? count : null,
          onChosen: onChosen,
          actions: tagActions(tag),
          isDraggable: isDraggable,
        );
      }

      return [
        SliverToBoxAdapter(child: _Title(title)),
        if (isDraggable)
          DraggableSliver(
            itemCount: tags.length,
            itemBuilder: tile,
            onHold: (index) =>
                _openActions(context, tagActions(tags[index].tag)),
            onMove: (from, to) => ref
                .read(tagOrderProvider.notifier)
                .move([for (final (:tag, count: _) in tags) tag], from, to),
          )
        else
          SliverList.builder(itemCount: tags.length, itemBuilder: tile),
      ];
    }

    List<_TileAction> filterActions(SavedFilter filter) => [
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
        onTap: () => ref.read(taskActionsProvider).deleteFilter(filter),
      ),
    ];

    Widget filterTile(BuildContext context, int index) {
      final (:filter, :count) = filters[index];
      return _FilterTile(
        key: ValueKey(filter.name),
        icon: Icons.bookmark_outline,
        name: filter.name,
        pin: Pin.filter(filter.name),
        count: hasCounts ? count : null,
        onChosen: onChosen,
        actions: filterActions(filter),
        isDraggable: canDrag,
      );
    }

    // Tiles need a surface when this is not in a drawer.
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
              sliver: SliverList.list(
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
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              sliver: canDrag
                  ? DraggableSliver(
                      itemCount: filters.length,
                      itemBuilder: filterTile,
                      onHold: (index) => _openActions(
                        context,
                        filterActions(filters[index].filter),
                      ),
                      onMove: ref.read(taskActionsProvider).moveFilter,
                    )
                  : SliverList.builder(
                      itemCount: filters.length,
                      itemBuilder: filterTile,
                    ),
            ),
            for (final sliver in [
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
            ])
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                sliver: sliver,
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              sliver: SliverList.list(
                children: [
                  const Divider(),
                  const SyncRow(),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.event_available_outlined),
                    title: Text(
                      texts.dayPlan,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    onTap: () {
                      onChosen();
                      DayPlanPage.open(context);
                    },
                  ),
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

void _openActions(BuildContext context, List<_TileAction> actions) =>
    showModalBottomSheet<void>(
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

/// Shows only tasks of [pin], or all tasks without it.
class _FilterTile extends ConsumerWidget {
  final IconData icon;
  final String name;
  final Pin? pin;
  final int? count;
  final VoidCallback onChosen;

  /// What can be done with a long tap.
  final List<_TileAction> actions;

  /// Whether the list handles a long tap.
  final bool isDraggable;

  const _FilterTile({
    super.key,
    required this.icon,
    required this.name,
    required this.pin,
    this.count,
    required this.onChosen,
    this.actions = const [],
    this.isDraggable = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    // "All tasks" also clears the search field.
    final isSelected =
        ref.watch(chosenFilterProvider)?.pin == pin &&
        (pin != null || ref.watch(filterProvider).query.trim().isEmpty);
    final openMenu = actions.isEmpty
        ? null
        : () => _openActions(context, actions);
    return Semantics(
      onLongPress: isDraggable ? openMenu : null,
      child: GestureDetector(
        onSecondaryTap: openMenu,
        child: ListTile(
          dense: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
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
          onLongPress: isDraggable ? null : openMenu,
        ),
      ),
    );
  }
}
