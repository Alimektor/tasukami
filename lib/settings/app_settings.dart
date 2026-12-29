import 'package:material_ui/material_ui.dart';
import 'package:tasukami/settings/setting.dart';

enum TaskLayout { compact, detailed }

enum AddTasksWith { quickPanel, taskForm }

/// How many lines a text of a task takes.
enum TextLines { three, one, all }

enum TextSize { normal, large }

enum TabLabels { open, all, none }

/// Settings that are used only in this application. Those that are common with
/// `tasu` are in config.toml.
abstract final class AppSettings {
  static final taskLayout = ChoiceSetting(
    'task_layout',
    TaskLayout.compact,
    title: (texts) => texts.taskLayout,
    labels: {
      TaskLayout.compact: (texts) => texts.taskLayoutCompact,
      TaskLayout.detailed: (texts) => texts.taskLayoutDetailed,
    },
  );

  static final addTasksWith = ChoiceSetting(
    'add_tasks_with',
    AddTasksWith.quickPanel,
    title: (texts) => texts.addTasksWith,
    labels: {
      AddTasksWith.quickPanel: (texts) => texts.quickPanel,
      AddTasksWith.taskForm: (texts) => texts.taskForm,
    },
  );

  static final textLines = ChoiceSetting(
    'text_lines',
    TextLines.three,
    title: (texts) => texts.textLines,
    labels: {
      TextLines.three: (texts) => texts.textLinesThree,
      TextLines.one: (texts) => texts.textLinesOne,
      TextLines.all: (texts) => texts.textLinesAll,
    },
  );

  static final theme = ChoiceSetting(
    'theme_mode',
    ThemeMode.system,
    title: (texts) => texts.theme,
    labels: {
      ThemeMode.system: (texts) => texts.themeSystem,
      ThemeMode.light: (texts) => texts.themeLight,
      ThemeMode.dark: (texts) => texts.themeDark,
    },
  );

  static final textSize = ChoiceSetting(
    'text_size',
    TextSize.normal,
    title: (texts) => texts.textSize,
    labels: {
      TextSize.normal: (texts) => texts.textSizeNormal,
      TextSize.large: (texts) => texts.textSizeLarge,
    },
  );

  static final showCat = SwitchSetting(
    'show_cat',
    true,
    title: (texts) => texts.showCat,
  );

  static final tabLabels = ChoiceSetting(
    'tab_labels',
    TabLabels.open,
    title: (texts) => texts.tabLabels,
    labels: {
      TabLabels.open: (texts) => texts.tabLabelsOpen,
      TabLabels.all: (texts) => texts.tabLabelsAll,
      TabLabels.none: (texts) => texts.tabLabelsNone,
    },
  );
}
