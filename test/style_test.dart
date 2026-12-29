import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/catppuccin.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/style/style_page.dart';

import 'support.dart';

void main() {
  test('texts are readable in all palettes with all accents', () {
    for (final palette in [
      Palette.latte,
      Palette.frappe,
      Palette.macchiato,
      Palette.mocha,
    ]) {
      for (final accent in Accent.values) {
        final scheme = AppTheme.of(
          palette,
          accent: accent.of(palette),
        ).colorScheme;
        for (final (text, background) in [
          (scheme.primary, scheme.surface),
          (scheme.primary, scheme.surfaceContainer),
          (scheme.onPrimary, scheme.primary),
          (scheme.onSurface, scheme.surface),
          (scheme.onSurface, scheme.surfaceContainer),
          (scheme.onSurfaceVariant, scheme.surface),
          (scheme.onSurfaceVariant, scheme.surfaceContainer),
          (scheme.onSecondaryContainer, scheme.secondaryContainer),
          (scheme.inversePrimary, scheme.inverseSurface),
        ]) {
          expect(
            AppTheme.contrast(text, background),
            greaterThanOrEqualTo(AppTheme.minContrast),
            reason: '${palette.base} ${accent.name}: $text on $background',
          );
        }
      }
    }
  });

  ThemeData themeOf(WidgetTester tester, {bool isDark = true}) {
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    return (isDark ? app.darkTheme : app.theme)!;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openStyle(WidgetTester tester) async {
    await openApp(tester, tasks: 'A\n');
    await changeSetting(tester, AppSettings.theme, ThemeMode.dark);
    await tap(tester, find.byIcon(Icons.settings_outlined));
    await tap(tester, find.text('Appearance'));
    await tap(tester, find.text('Custom Style'));
    expect(find.byType(StylePage), findsOneWidget);
  }

  testWidgets('changes the palette and the accent', (tester) async {
    await openStyle(tester);
    await tap(tester, find.text('Frappé'));
    await tap(tester, find.text('Yellow'));
    final scheme = themeOf(tester).colorScheme;
    expect(scheme.surface, Palette.frappe.base);
    expect(scheme.primary, Palette.frappe.yellow);
    expect(
      themeOf(tester, isDark: false).colorScheme.surface,
      Palette.latte.base,
    );
  });
}
