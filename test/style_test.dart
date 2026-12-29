import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tasukami/app_theme.dart';
import 'package:tasukami/catppuccin.dart';
import 'package:tasukami/settings/app_settings.dart';
import 'package:tasukami/style/custom_style.dart';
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
    await tester.pumpAndSettle();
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

  test('makes other colors from the background and the text', () {
    final style = CustomStyle.parse(
      '[dark]\nbackground = "#000"\ntext = "#ffffff"\n',
    );
    final (palette, accent) = style.applyTo(Palette.mocha);
    expect(accent, isNull);
    final scheme = AppTheme.of(palette).colorScheme;
    expect(scheme.surface, const Color(0xFF000000));
    expect(scheme.surfaceContainer, isNot(Palette.mocha.surface0));
    expect(
      AppTheme.contrast(scheme.onSurfaceVariant, scheme.surfaceContainer),
      greaterThan(AppTheme.minContrast),
    );
    expect(style.applyTo(Palette.latte).$1.base, Palette.latte.base);
  });

  test('reads colors', () {
    expect(parseColor(' #CBA6F7 '), const Color(0xFFCBA6F7));
    expect(parseColor('abc'), const Color(0xFFAABBCC));
    for (final wrong in ['', '#', '#12345', '#gggggg', 'red']) {
      expect(parseColor(wrong), isNull, reason: wrong);
    }
  });

  testWidgets('uses custom colors after saving', (tester) async {
    await openStyle(tester);
    await tap(tester, find.text('Custom Colors'));
    await tap(tester, find.text('Text').last);
    await tester.enterText(find.byType(TextField), '#333333');
    await tap(tester, find.text('Choose'));
    // On the dark background.
    await tester.ensureVisible(find.textContaining('hard to read'));
    expect(themeOf(tester).colorScheme.onSurface, Palette.mocha.text);
    await tap(tester, find.text('Save'));
    expect(themeOf(tester).colorScheme.onSurface, const Color(0xFF333333));
    await tap(tester, find.text('Reset'));
    expect(themeOf(tester).colorScheme.onSurface, Palette.mocha.text);
    expect(find.textContaining('hard to read'), findsNothing);
  });

  test('shows the line of an error', () {
    void check(String text, int line, StyleErrorKind kind) => expect(
      () => CustomStyle.parse(text),
      throwsA(
        isA<StyleException>()
            .having((e) => e.line, 'line', line)
            .having((e) => e.kind, 'kind', kind),
      ),
      reason: text,
    );
    check('[dark]\naccent "#fff"', 2, StyleErrorKind.syntax);
    check('# Colors\n\n[blue]', 3, StyleErrorKind.unknownSection);
    check('acent = "#fff"', 1, StyleErrorKind.unknownName);
    check('accent = "#ffff"', 1, StyleErrorKind.wrongColor);
  });

  test('reads its own text, comments and colors of both themes', () {
    final style = CustomStyle.of([
      (Palette.latte, Palette.latte.mauve),
      (Palette.mocha, Palette.mocha.mauve),
    ]);
    expect(CustomStyle.parse(style.source).source, style.source);
    final both = CustomStyle.parse('accent = "#123456" # Blue\r\n');
    for (final theme in Brightness.values) {
      expect(both[theme], {StyleColor.accent: const Color(0xFF123456)});
    }
  });

  testWidgets('applies the text of a style', (tester) async {
    await openStyle(tester);
    await tap(tester, find.text('Style Text'));
    final field = find.byType(TextField);
    expect(
      tester.widget<TextField>(field).controller!.text,
      contains('accent = "#cba6f7"'),
    );
    await tester.enterText(field, '[dark]\nbackground = "#000000"');
    await tap(tester, find.text('Apply'));
    expect(themeOf(tester).colorScheme.surface, const Color(0xFF000000));

    await tester.enterText(field, '[dark]\nbackground = "black"');
    await tap(tester, find.text('Apply'));
    expect(find.textContaining('Line 2:'), findsOneWidget);
    expect(themeOf(tester).colorScheme.surface, const Color(0xFF000000));

    await tap(tester, find.text('Reset'));
    expect(find.textContaining('Line 2:'), findsNothing);
    expect(themeOf(tester).colorScheme.surface, Palette.mocha.base);
  });
}
