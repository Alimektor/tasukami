import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/catppuccin.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/settings_provider.dart';
import 'package:tasukami/style/custom_style.dart';

typedef Themes = ({ThemeData light, ThemeData dark});

/// The chosen Catppuccin palettes with their accents, the light one first.
final palettesProvider = Provider<List<(Palette, Color accent)>>((ref) {
  final accent = ref.watchSetting(AppSettings.accent);
  final dark = ref.watchSetting(AppSettings.darkPalette).palette;
  return [
    for (final palette in [Palette.latte, dark]) (palette, accent.of(palette)),
  ];
});

/// The style of the user, or `null` if Catppuccin is used.
final customStyleProvider = Provider<CustomStyle?>((ref) {
  final source = switch (ref.watchSetting(AppSettings.styleKind)) {
    StyleKind.catppuccin => null,
    StyleKind.colors => ref.watchSetting(AppSettings.customColors),
    StyleKind.text => ref.watchSetting(AppSettings.styleText),
  };
  return source == null ? null : CustomStyle.parse(source);
});

final themesProvider = Provider<Themes>(
  (ref) => themesOf(
    ref.watch(palettesProvider),
    ref.watch(customStyleProvider) ?? const CustomStyle(),
  ),
);

/// Themes with [style] on top of [palettes].
Themes themesOf(List<(Palette, Color accent)> palettes, CustomStyle style) {
  final [light, dark] = [
    for (final (palette, accent) in palettes)
      if (style.applyTo(palette) case (final changed, final custom))
        AppTheme.of(changed, accent: custom ?? accent),
  ];
  return (light: light, dark: dark);
}
