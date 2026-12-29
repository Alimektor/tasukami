import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_page.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/task_actions.dart';
import 'package:tasukami/task_list_page.dart';
import 'package:tasukami/task_list_provider.dart';

/// Tabs of the application, in their order.
enum HomeTab { tasks, settings }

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
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(homeTabProvider);
    final tabs = ref.read(homeTabProvider.notifier);
    return PopScope(
      // The back gesture returns to tasks first.
      canPop: tab == HomeTab.tasks,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) tabs.open(HomeTab.tasks);
      },
      child: Scaffold(
        body: IndexedStack(
          index: tab.index,
          children: [
            for (final tab in HomeTab.values)
              switch (tab) {
                HomeTab.tasks => const TaskListPage(),
                HomeTab.settings => const SettingsPage(),
              },
          ],
        ),
        // Here and not in the page, so that messages are above it.
        floatingActionButton:
            tab == HomeTab.tasks && ref.watch(taskListProvider).hasValue
            ? FloatingActionButton(
                tooltip: Texts.of(context).newTask,
                onPressed: ref.read(taskActionsProvider).addTask,
                child: const Icon(Icons.add),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab.index,
          onDestinationSelected: (index) => tabs.open(HomeTab.values[index]),
          labelBehavior: switch (ref.setting(AppSettings.tabLabels)) {
            TabLabels.open =>
              NavigationDestinationLabelBehavior.onlyShowSelected,
            TabLabels.all => NavigationDestinationLabelBehavior.alwaysShow,
            TabLabels.none => NavigationDestinationLabelBehavior.alwaysHide,
          },
          destinations: [
            for (final tab in HomeTab.values) _destinationOf(tab, context),
          ],
        ),
      ),
    );
  }

  static NavigationDestination _destinationOf(
    HomeTab tab,
    BuildContext context,
  ) {
    final texts = Texts.of(context);
    final (icon, selected, label) = switch (tab) {
      HomeTab.tasks => (
        Icons.check_circle_outline,
        Icons.check_circle,
        texts.tasks,
      ),
      HomeTab.settings => (
        Icons.settings_outlined,
        Icons.settings,
        texts.settings,
      ),
    };
    return NavigationDestination(
      icon: Icon(icon),
      selectedIcon: Icon(selected),
      label: label,
    );
  }
}
