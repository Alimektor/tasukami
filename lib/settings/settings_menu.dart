import 'package:material_ui/material_ui.dart';
import 'package:tasukami/l10n/texts.dart';
import 'package:tasukami/reminders/reminder_settings.dart';
import 'package:tasukami/settings/about_section.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings/setting.dart';
import 'package:tasukami/style/style_tile.dart';
import 'package:tasukami/sync_settings.dart';

/// A group of settings.
class SettingsMenu {
  final IconData icon;
  final Label title;
  final List<Setting<Object?>> settings;

  /// Rare settings, which are hidden until the user opens them.
  final List<Setting<Object?>> advanced;

  /// Is shown above [settings].
  final Widget? content;

  /// Other words to find [content] with search.
  final List<Label> keywords;

  const SettingsMenu({
    required this.icon,
    required this.title,
    this.settings = const [],
    this.advanced = const [],
    this.content,
    this.keywords = const [],
  });

  static final List<SettingsMenu> all = [
    SettingsMenu(
      icon: Icons.checklist,
      title: (texts) => texts.tasks,
      settings: [
        AppSettings.taskLayout,
        AppSettings.addTasksWith,
        AppSettings.doneTasks,
        AppSettings.autoArchive,
        AppSettings.futureTasks,
        AppSettings.rememberFilter,
      ],
      advanced: [
        AppSettings.textLines,
        AppSettings.showFilterButton,
        AppSettings.overdueTasks,
        AppSettings.undoMessages,
      ],
    ),
    SettingsMenu(
      icon: Icons.swipe_outlined,
      title: (texts) => texts.gestures,
      settings: [
        AppSettings.swipeRight,
        AppSettings.swipeLeft,
        AppSettings.longTap,
      ],
    ),
    SettingsMenu(
      icon: Icons.calendar_month_outlined,
      title: (texts) => texts.calendar,
      settings: [AppSettings.showStarts, AppSettings.showRepetitions],
      advanced: [
        AppSettings.untimedTasks,
        AppSettings.periodSwitch,
        AppSettings.pullPeriod,
      ],
    ),
    SettingsMenu(
      icon: Icons.bar_chart,
      title: (texts) => texts.stats,
      settings: [AppSettings.taskRate, AppSettings.defaultEstimate],
      advanced: [
        AppSettings.countDays,
        AppSettings.countRepetitions,
        AppSettings.workloadTasks,
      ],
    ),
    SettingsMenu(
      icon: Icons.notifications_outlined,
      title: (texts) => texts.reminders,
      settings: [
        AppSettings.tasksWithTime,
        AppSettings.morningSummary,
        AppSettings.summaryTime,
      ],
      content: const ReminderSettings(),
    ),
    SettingsMenu(
      icon: Icons.palette_outlined,
      title: (texts) => texts.appearance,
      settings: [
        AppSettings.theme,
        AppSettings.textSize,
        AppSettings.timeFormat,
        AppSettings.showCat,
      ],
      content: const StyleTile(),
      keywords: [
        (texts) => texts.customStyle,
        (texts) => texts.customColors,
        (texts) => texts.styleText,
        (texts) => texts.darkPalette,
        (texts) => texts.accent,
      ],
      advanced: [
        AppSettings.tabLabels,
        AppSettings.filterOrder,
        AppSettings.tagOrder,
        AppSettings.showTagCounts,
        AppSettings.completionEffect,
        AppSettings.adaptToWidth,
      ],
    ),
    SettingsMenu(
      icon: Icons.sync,
      title: (texts) => texts.synchronization,
      settings: [
        AppSettings.syncMode,
        AppSettings.syncInterval,
        AppSettings.commitMessage,
      ],
      content: const SyncSettings(),
      keywords: [
        (texts) => texts.shareSettings,
        (texts) => texts.sshKey,
        (texts) => texts.token,
      ],
    ),
    SettingsMenu(
      icon: Icons.info_outline,
      title: (texts) => texts.about,
      content: const AboutSection(),
      keywords: [
        (texts) => texts.version,
        (texts) => texts.sourceCode,
        (texts) => texts.licenses,
      ],
    ),
  ];

  /// Everything that is stored, also what is changed outside of menus.
  static Iterable<Setting<Object?>> get allSettings => [
    AppSettings.sorting,
    AppSettings.calendarPeriod,
    AppSettings.statsPeriod,
    AppSettings.styleKind,
    AppSettings.customColors,
    AppSettings.styleText,
    AppSettings.darkPalette,
    AppSettings.accent,
    for (final menu in all) ...[...menu.settings, ...menu.advanced],
  ];
}

/// Something found in [SettingsMenu.all]. The [setting] is `null` if it is the
/// menu itself or its content.
typedef FoundSetting = ({
  SettingsMenu menu,
  Setting<Object?>? setting,
  String title,
});

/// Finds settings by names and values, also those in "Advanced".
List<FoundSetting> findSettings(String query, Texts texts) {
  final words = query.toLowerCase().split(' ').where((e) => e.isNotEmpty);
  if (words.isEmpty) return const [];
  bool matches(Iterable<String> parts) {
    final text = parts.join(' ').toLowerCase();
    return words.every(text.contains);
  }

  return [
    for (final menu in SettingsMenu.all) ...[
      if (matches([menu.title(texts)]))
        (menu: menu, setting: null, title: menu.title(texts)),
      for (final keyword in menu.keywords)
        if (matches([keyword(texts)]))
          (menu: menu, setting: null, title: keyword(texts)),
      for (final setting in [...menu.settings, ...menu.advanced])
        if (matches([
          setting.title(texts),
          ?setting.help?.call(texts),
          if (setting is ChoiceSetting)
            for (final label in setting.labels.values) label(texts),
        ]))
          (menu: menu, setting: setting, title: setting.title(texts)),
    ],
  ];
}
