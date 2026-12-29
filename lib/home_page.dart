import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/selection.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_page.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/shortcuts.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_page.dart';
import 'package:tasukami/task_list_provider.dart';
import 'package:tasukami/wide_window.dart';

/// Tabs of the application, in their order.
enum HomeTab {
  tasks(Icons.check_circle_outline, Icons.check_circle),
  settings(Icons.settings_outlined, Icons.settings);

  final IconData icon;
  final IconData openIcon;

  const HomeTab(this.icon, this.openIcon);

  String label(Texts texts) => switch (this) {
    tasks => texts.tasks,
    settings => texts.settings,
  };
}

final homeTabProvider = NotifierProvider<HomeTabNotifier, HomeTab>(
  HomeTabNotifier.new,
);

class HomeTabNotifier extends Notifier<HomeTab> {
  @override
  HomeTab build() => HomeTab.tasks;

  void open(HomeTab tab) => state = tab;
}

/// Shows the open tab and the bottom menu.
class HomePage extends ConsumerWidget {
  static final _pagesKey = GlobalKey();

  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(homeTabProvider);
    final tabs = ref.read(homeTabProvider.notifier);
    final isSelecting = ref.watch(
      selectionProvider.select((state) => state != null),
    );
    final isWide = isWideWindow(context, ref);
    final pages = IndexedStack(
      // Pages keep their state when the window becomes wide.
      key: _pagesKey,
      index: tab.index,
      children: [
        for (final tab in HomeTab.values)
          switch (tab) {
            HomeTab.tasks => const TaskListPage(),
            HomeTab.settings => const SettingsPage(),
          },
      ],
    );
    return PopScope(
      // The back gesture returns to tasks first.
      canPop: tab == HomeTab.tasks && !isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (tab == HomeTab.tasks) ref.read(selectionProvider.notifier).close();
        tabs.open(HomeTab.tasks);
      },
      child: ShortcutsHandler(
        child: Scaffold(
          body: isWide
              ? Row(
                  children: [
                    _SideTabs(tab: tab, onChosen: tabs.open),
                    const VerticalDivider(width: 1),
                    Expanded(child: pages),
                  ],
                )
              : pages,
          // Here and not in the page, so that messages are above it.
          floatingActionButton:
              tab == HomeTab.tasks &&
                  !isSelecting &&
                  ref.watch(taskListProvider).hasValue
              ? FloatingActionButton(
                  tooltip: AppShortcut.newTask.describe(
                    Texts.of(context).newTask,
                  ),
                  onPressed: ref.read(taskActionsProvider).addTask,
                  child: const Icon(Icons.add),
                )
              : null,
          bottomNavigationBar: isWide
              ? null
              : _BottomTabs(tab: tab, onChosen: tabs.open),
        ),
      ),
    );
  }
}

class _BottomTabs extends ConsumerWidget {
  final HomeTab tab;
  final void Function(HomeTab tab) onChosen;

  const _BottomTabs({required this.tab, required this.onChosen});

  @override
  Widget build(BuildContext context, WidgetRef ref) => NavigationBar(
    selectedIndex: tab.index,
    onDestinationSelected: (index) => onChosen(HomeTab.values[index]),
    labelBehavior: switch (ref.setting(AppSettings.tabLabels)) {
      TabLabels.open => NavigationDestinationLabelBehavior.onlyShowSelected,
      TabLabels.all => NavigationDestinationLabelBehavior.alwaysShow,
      TabLabels.none => NavigationDestinationLabelBehavior.alwaysHide,
    },
    destinations: [
      for (final tab in HomeTab.values)
        NavigationDestination(
          icon: Icon(tab.icon),
          selectedIcon: Icon(tab.openIcon),
          label: tab.label(Texts.of(context)),
        ),
    ],
  );
}

/// Tabs at the side of a wide window.
class _SideTabs extends ConsumerWidget {
  final HomeTab tab;
  final void Function(HomeTab tab) onChosen;

  const _SideTabs({required this.tab, required this.onChosen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = Texts.of(context);
    return NavigationRail(
      selectedIndex: tab.index,
      onDestinationSelected: (index) => onChosen(HomeTab.values[index]),
      labelType: switch (ref.setting(AppSettings.tabLabels)) {
        TabLabels.open => NavigationRailLabelType.selected,
        TabLabels.all => NavigationRailLabelType.all,
        TabLabels.none => NavigationRailLabelType.none,
      },
      destinations: [
        for (final tab in HomeTab.values)
          NavigationRailDestination(
            icon: Tooltip(
              message: tab.label(texts),
              excludeFromSemantics: true,
              child: Icon(tab.icon),
            ),
            selectedIcon: Icon(tab.openIcon),
            label: Text(tab.label(texts)),
          ),
      ],
    );
  }
}
