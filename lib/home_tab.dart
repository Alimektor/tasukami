import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';

/// Tabs of the application, in their order.
enum HomeTab {
  tasks(Icons.check_circle_outline, Icons.check_circle),
  calendar(Icons.calendar_month_outlined, Icons.calendar_month),
  stats(Icons.insert_chart_outlined, Icons.insert_chart),
  settings(Icons.settings_outlined, Icons.settings);

  final IconData icon;
  final IconData openIcon;

  const HomeTab(this.icon, this.openIcon);

  /// Whether it has a list of tasks.
  bool get hasTasks => this == tasks || this == calendar;

  String label(Texts texts) => switch (this) {
    tasks => texts.tasks,
    calendar => texts.calendar,
    stats => texts.stats,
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
