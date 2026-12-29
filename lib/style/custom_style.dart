import 'dart:convert';
import 'dart:ui';

import 'package:tasukami/app_theme.dart';
import 'package:tasukami/catppuccin.dart';

/// Colors that the user can change. The name is used in the text of a style.
enum StyleColor {
  background,
  text,
  accent,
  surface,
  secondary,
  tertiary,
  error,
}

/// Changed colors of one theme.
typedef StyleColors = Map<StyleColor, Color>;

enum StyleErrorKind { syntax, unknownSection, unknownName, wrongColor }

/// What is wrong in the text of a style, and where.
class StyleException implements Exception {
  /// The number of the line, starting with 1.
  final int line;
  final StyleErrorKind kind;

  /// The wrong part of the line.
  final String part;

  const StyleException(this.line, this.kind, this.part);

  @override
  String toString() => 'StyleException: line $line, ${kind.name}: $part';
}

/// Colors of both themes, which are stored as text:
///
/// ```toml
/// [dark]
/// accent = "#cba6f7"
/// ```
///
/// Colors that are not there are made from the others or from Catppuccin.
class CustomStyle {
  final Map<Brightness, StyleColors> _colors;

  const CustomStyle([this._colors = const {}]);

  static final _section = RegExp(r'^\[\s*(\w+)\s*\]$');
  static final _line = RegExp(r'^([\w-]+)\s*=\s*"([^"]*)"$');
  static final _comment = RegExp(r'^((?:[^"#]|"[^"]*")*)#.*$');

  /// Throws a [StyleException] if [text] has an error.
  factory CustomStyle.parse(String text) {
    final colors = <Brightness, StyleColors>{};
    // Without a section, colors are for both themes.
    var themes = Brightness.values;
    for (final (index, raw) in const LineSplitter().convert(text).indexed) {
      final line = (_comment.firstMatch(raw)?[1] ?? raw).trim();
      if (line.isEmpty) continue;
      Never fail(StyleErrorKind kind, String part) =>
          throw StyleException(index + 1, kind, part);
      if (_section.firstMatch(line) case final match?) {
        final theme = Brightness.values.asNameMap()[match[1]!];
        if (theme == null) fail(StyleErrorKind.unknownSection, match[1]!);
        themes = [theme];
        continue;
      }
      final match = _line.firstMatch(line);
      if (match == null) fail(StyleErrorKind.syntax, line);
      final name = StyleColor.values.asNameMap()[match[1]!];
      if (name == null) fail(StyleErrorKind.unknownName, match[1]!);
      final color = parseColor(match[2]!);
      if (color == null) fail(StyleErrorKind.wrongColor, match[2]!);
      for (final theme in themes) {
        (colors[theme] ??= {})[name] = color;
      }
    }
    return CustomStyle(colors);
  }

  static bool isValid(String text) {
    try {
      CustomStyle.parse(text);
      return true;
    } on StyleException {
      return false;
    }
  }

  /// The current colors of [palettes], as an example to change.
  factory CustomStyle.of(Iterable<(Palette, Color accent)> palettes) =>
      CustomStyle({
        for (final (palette, accent) in palettes)
          palette.brightness: {
            StyleColor.background: palette.base,
            StyleColor.text: palette.text,
            StyleColor.accent: accent,
            StyleColor.surface: _surfaceOf(palette),
            StyleColor.secondary: palette.pink,
            StyleColor.tertiary: palette.teal,
            StyleColor.error: palette.red,
          },
      });

  StyleColors operator [](Brightness theme) => _colors[theme] ?? const {};

  CustomStyle withColor(Brightness theme, StyleColor name, Color color) =>
      CustomStyle({
        ..._colors,
        theme: {...this[theme], name: color},
      });

  /// The text for [CustomStyle.parse].
  String get source => [
    for (final theme in Brightness.values.reversed)
      if (this[theme].isNotEmpty)
        [
          '[${theme.name}]',
          for (final name in StyleColor.values)
            if (this[theme][name] case final color?)
              '${name.name} = "${formatColor(color)}"',
          '',
        ].join('\n'),
  ].join('\n');

  /// [palette] with colors of this style, and the accent.
  (Palette, Color? accent) applyTo(Palette palette) {
    final colors = this[palette.brightness];
    final background = colors[StyleColor.background];
    final text = colors[StyleColor.text];
    var result = palette;
    if (background != null || text != null) {
      result = _derive(
        palette,
        background ?? palette.base,
        text ?? palette.text,
      );
    }
    return (
      result.copyWith(
        pink: colors[StyleColor.secondary],
        teal: colors[StyleColor.tertiary],
        red: colors[StyleColor.error],
        // Cards are different colors of the palette in two themes.
        surface0: palette.brightness == Brightness.dark
            ? colors[StyleColor.surface]
            : null,
        mantle: palette.brightness == Brightness.light
            ? colors[StyleColor.surface]
            : null,
      ),
      colors[StyleColor.accent],
    );
  }

  static Color _surfaceOf(Palette palette) =>
      palette.brightness == Brightness.dark ? palette.surface0 : palette.mantle;

  /// Other surfaces are between the background and the text.
  static Palette _derive(Palette palette, Color background, Color text) {
    Color mix(double part) => Color.lerp(background, text, part)!;
    final isDark = palette.brightness == Brightness.dark;
    final card = mix(isDark ? 0.1 : 0.05);
    return palette.copyWith(
      base: background,
      text: text,
      subtext1: AppTheme.readable(mix(0.85), text, [background, card]),
      overlay0: mix(0.5),
      surface2: mix(0.35),
      surface1: mix(isDark ? 0.2 : 0.3),
      surface0: isDark ? card : mix(0.15),
      mantle: isDark ? _darken(background, 0.2) : card,
      crust: isDark ? _darken(background, 0.4) : mix(0.1),
    );
  }

  static Color _darken(Color color, double part) => color.withValues(
    red: color.r * (1 - part),
    green: color.g * (1 - part),
    blue: color.b * (1 - part),
  );
}

/// Reads "#rrggbb" or "#rgb". Returns `null` if [text] is something else.
Color? parseColor(String text) {
  final match = RegExp(r'^#?([0-9a-fA-F]{6}|[0-9a-fA-F]{3})$')
      .firstMatch(text.trim());
  if (match == null) return null;
  var digits = match[1]!;
  if (digits.length == 3) {
    digits = digits.split('').map((digit) => digit * 2).join();
  }
  int part(int start) =>
      int.parse(digits.substring(start, start + 2), radix: 16);
  return Color.fromARGB(255, part(0), part(2), part(4));
}

String formatColor(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
