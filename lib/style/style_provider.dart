import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/catppuccin.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';

typedef Themes = ({ThemeData light, ThemeData dark});

/// Themes with the chosen colors.
final themesProvider = Provider<Themes>((ref) {
  final accent = ref.watchSetting(AppSettings.accent);
  final dark = ref.watchSetting(AppSettings.darkPalette).palette;
  return (
    light: AppTheme.of(Palette.latte, accent: accent.of(Palette.latte)),
    dark: AppTheme.of(dark, accent: accent.of(dark)),
  );
});
