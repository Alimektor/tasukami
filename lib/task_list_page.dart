import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/cat.dart';
import 'package:tasukami/chosen_filter.dart';
import 'package:tasukami/error_message.dart';
import 'package:tasukami/examples.dart';
import 'package:tasukami/filter_bar.dart';
import 'package:tasukami/filter_page.dart';
import 'package:tasukami/filter_provider.dart';
import 'package:tasukami/held_tasks.dart';
import 'package:tasukami/home_tab.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/leaving.dart';
import 'package:tasukami/pins_row.dart';
import 'package:tasukami/reminders/reminders_provider.dart';
import 'package:tasukami/saved_filters_provider.dart';
import 'package:tasukami/section_header.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/selection_bar.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/shortcuts.dart';
import 'package:tasukami/side_menu.dart';
import 'package:tasukami/sort_button.dart';
import 'package:tasukami/stats/shared_stats.dart';
import 'package:tasukami/sync_notifier.dart';
import 'package:tasukami/sync_services.dart';
import 'package:tasukami/sync_setup_page.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_gestures.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/task_tile.dart';
import 'package:tasukami/today_tasks.dart';
import 'package:tasukami/wide_window.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Shows tasks and lets the user add, complete, edit and delete them.
class TaskListPage extends ConsumerStatefulWidget {
  const TaskListPage({super.key});

  @override
  ConsumerState<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends ConsumerState<TaskListPage> {
  late final AppLifecycleListener _lifecycle;

  TaskListNotifier get _tasks => ref.read(taskListProvider.notifier);

  TaskActions get _actions => ref.read(taskActionsProvider);

  @override
  void initState() {
    super.initState();
    // Another program could change the file in the meantime.
    _lifecycle = AppLifecycleListener(
      onResume: () async {
        await _refresh();
        if (!mounted) return;
        unawaited(ref.read(remindersProvider.notifier).checkAccess());
        await ref.read(syncProvider.notifier).onOpened();
      },
      onHide: () => ref.read(syncProvider.notifier).onHidden(),
      onExitRequested: () async {
        await ref.read(syncProvider.notifier).onExit();
        return AppExitResponse.exit;
      },
    );
    // Providers can not be changed while widgets are being built.
    Future.microtask(() {
      if (mounted) ref.read(syncProvider.notifier).onOpened();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final (tasksError, filtersError) = await (
      _tasks.refresh(),
      ref.read(savedFiltersProvider.notifier).refresh(),
    ).wait;
    _actions.showError(tasksError ?? filtersError);
  }

  /// Synchronizes tasks, or only reads them again without a repository.
  Future<void> _pull() async {
    final providers = ref.read(syncProvidersProvider).value ?? const [];
    await (providers.isEmpty ? _refresh() : _actions.sync());
  }

  void _openSettings() =>
      ref.read(homeTabProvider.notifier).open(HomeTab.settings);

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(taskListProvider);
    if (isWideWindow(context, ref)) {
      return Row(
        children: [
          SizedBox(width: 280, child: SideMenu(onChosen: () {})),
          const VerticalDivider(width: 1),
          Expanded(child: Scaffold(body: _buildBody(tasks))),
        ],
      );
    }
    return Scaffold(
      drawer: Drawer(child: SideMenu(onChosen: () => Navigator.pop(context))),
      body: _buildBody(tasks),
    );
  }

  Widget _buildBody(AsyncValue<List<TaskEntry>> tasks) {
    return EdgeGuard(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: switch (tasks) {
              AsyncValue(hasValue: true, :final value) => _buildTasks(value!),
              AsyncValue(isLoading: true) => CatMessage(
                mood: CatMood.asleep,
                title: Texts.of(context).loadingTasks,
              ),
              AsyncValue(:final error) => CatMessage(
                mood: CatMood.worried,
                title: Texts.of(context).loadingFailed,
                text: messageOf(error!),
                action: Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: _openSettings,
                      child: Text(Texts.of(context).settings),
                    ),
                    FilledButton(
                      onPressed: _refresh,
                      child: Text(Texts.of(context).tryAgain),
                    ),
                  ],
                ),
              ),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTasks(List<TaskEntry> entries) {
    final isSelecting = ref.watch(
      selectionProvider.select((state) => state != null),
    );
    return Column(
      children: [
        _Header(entries: entries, hasButtons: !isSelecting),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: isSelecting ? const SelectionBar() : const FilterBar(),
        ),
        if (!isSelecting) const PinsRow(),
        if (entries.examples.isNotEmpty) _buildExamples(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _pull,
            child: _buildList(ref.watch(shownSectionsProvider)),
          ),
        ),
      ],
    );
  }

  Widget _buildExamples() {
    final texts = Texts.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(texts.examplesHelp),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: _actions.removeExamples,
                child: Text(texts.removeExamples),
              ),
              TextButton(
                onPressed: () => SyncSetupPage.open(context),
                child: Text(texts.connectWithGit),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<TaskGroup> sections) {
    if (sections.isEmpty) {
      final texts = Texts.of(context);
      final entries = ref.watch(taskListProvider).value ?? const [];
      final hasTasks = entries.pending.isNotEmpty;
      final hasDone = entries.isNotEmpty;
      final message = ref.watch(conditionProvider) != null
          ? CatMessage(
              mood: CatMood.awake,
              title: Texts.of(context).noMatchingTasks,
              action: FilledButton(
                onPressed: () {
                  ref.read(chosenPinProvider.notifier).choose(null);
                  ref.read(filterProvider.notifier).setQuery('');
                },
                child: Text(Texts.of(context).clearFilter),
              ),
            )
          : hasTasks
          ? CatMessage(
              mood: CatMood.happy,
              title: texts.nothingNow,
              text: texts.nothingNowHelp,
            )
          : hasDone
          ? CatMessage(mood: CatMood.happy, title: texts.allDone)
          : CatMessage(
              mood: CatMood.asleep,
              title: Texts.of(context).noTasks,
              text: Texts.of(context).noTasksHint,
            );
      // It can be pulled down too.
      return CustomScrollView(slivers: [SliverFillRemaining(child: message)]);
    }
    final isDoneOpen = ref.watch(isDoneOpenProvider);
    final leaving = ref.watch(heldTasksProvider)?.leaving ?? const {};
    // All sections are in one list, because it creates only visible rows. There
    // can be hundreds of sections, one for every date.
    final rows = <_Row>[
      for (final section in sections) ...[
        (section: section, entry: null),
        if (section.title.kind != TaskGroupKind.done || isDoneOpen)
          for (final entry in section.entries) (section: section, entry: entry),
      ],
    ];
    late final places = {
      for (final (index, row) in rows.indexed) _keyOf(row): index,
    };
    return CustomScrollView(
      slivers: [
        SliverList.builder(
          itemCount: rows.length,
          // Rows keep their state when others appear or disappear above them.
          findChildIndexCallback: (key) => places[key],
          itemBuilder: (context, index) {
            final row = rows[index];
            final (:section, :entry) = row;
            if (entry == null) {
              return Padding(
                key: _keyOf(row),
                padding: const EdgeInsets.fromLTRB(24, 0, 16, 0),
                child: switch (section.title.kind) {
                  TaskGroupKind.all => const SizedBox(height: 16),
                  TaskGroupKind.done => SectionHeader(
                    section,
                    isOpen: isDoneOpen,
                    onToggle: ref.read(isDoneOpenProvider.notifier).toggle,
                  ),
                  _ => SectionHeader(section),
                },
              );
            }
            return Leaving(
              key: _keyOf(row),
              isLeaving: leaving.contains(entry),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TaskTile(entry),
              ),
            );
          },
        ),
        // The last task must not be under the button.
        const SliverPadding(padding: EdgeInsets.only(bottom: 88)),
      ],
    );
  }
}

/// A task of the list, or the title of its [section] without an [entry].
typedef _Row = ({TaskGroup section, TaskEntry? entry});

/// A task with several projects is in several sections.
Key _keyOf(_Row row) => ValueKey((row.section.title, row.entry));

class _MenuButton extends ConsumerWidget {
  const _MenuButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    final hasError =
        ref.watch(syncProvider).error != null ||
        ref.watch(syncProvidersProvider).hasError;
    return IconButton(
      tooltip: hasError ? texts.openFiltersError : texts.openFilters,
      onPressed: Scaffold.of(context).openDrawer,
      icon: Badge(isLabelVisible: hasError, child: const Icon(Icons.menu)),
    );
  }
}

/// The number of done or found tasks and buttons of the list in one low line, because the
/// space of a phone is for tasks.
class _Header extends ConsumerWidget {
  final List<TaskEntry> entries;
  final bool hasButtons;

  const _Header({required this.entries, required this.hasButtons});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    final left = entries.pending.length;
    final isTodayDone = left > 0 && entries.isTodayDone();
    final isTooBusy = entries.isTodayTooBusy(
      rate: ref.watch(statsTimeProvider(AppSettings.taskRate)),
      estimate: ref.watch(statsTimeProvider(AppSettings.defaultEstimate)),
    );
    final count = texts.tasksDone(entries.length - left, entries.length);
    // With a filter, it is more important how many tasks it shows.
    final found = ref.watch(conditionProvider) == null
        ? null
        : ref.watch(visibleTasksProvider).length;
    final (title, details) = switch (left) {
      _ when found != null => (texts.tasksFound(found), null),
      _ when entries.isEmpty => ('Tasukami', null),
      0 => (texts.allDone, count),
      _ when isTodayDone => (texts.allDoneToday, count),
      _ when isTooBusy => (count, texts.todayTooBusy),
      _ => (count, null),
    };
    final hasMenu = hasButtons && !isWideWindow(context, ref);
    return Container(
      // The same without buttons, or the list would jump.
      height: 48,
      padding: EdgeInsets.fromLTRB(hasMenu ? 8 : 16, 0, 8, 0),
      child: Row(
        children: [
          if (hasMenu) const _MenuButton(),
          Cat(
            size: 32,
            mood: switch (left) {
              _ when entries.isEmpty => CatMood.asleep,
              _ when left == 0 || isTodayDone => CatMood.happy,
              _ when isTooBusy => CatMood.worried,
              _ => CatMood.awake,
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            // It never takes a second line, or the list would jump when a
            // task is completed.
            child: Text.rich(
              TextSpan(
                text: title,
                children: [
                  if (details != null)
                    TextSpan(
                      text: '  $details',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              style: theme.textTheme.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (hasButtons) ...[
            if (ref.setting(AppSettings.showFilterButton))
              IconButton(
                tooltip: AppShortcut.filter.describe(texts.filter),
                onPressed: () => FilterPage.open(context),
                icon: const Icon(Icons.filter_alt_outlined),
              ),
            const SortButton(),
          ],
        ],
      ),
    );
  }
}
