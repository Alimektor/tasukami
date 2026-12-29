import 'package:material_ui/material_ui.dart';
import 'package:tasukami/settings/setting.dart';

enum TextSize { normal, large }

enum TabLabels { open, all, none }

/// Settings that are used only in this application. Those that are common with
/// `tasu` are in config.toml.
abstract final class AppSettings {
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
