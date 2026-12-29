import 'package:material_ui/material_ui.dart';
import 'package:tasukami/catppuccin.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Themes of the application. The rules are in DESIGN.md.
abstract final class AppTheme {
  /// Text must have at least this contrast with its background.
  static const minContrast = 4.5;

  static ThemeData of(Palette palette, {Color? accent}) {
    final Palette(:brightness, :text, :base, :crust) = palette;
    final isDark = brightness == Brightness.dark;
    final surface = isDark ? palette.surface0 : palette.mantle;
    // Names of buttons have this color too, and some accents are too light.
    final primary = readable(accent ?? palette.mauve, text, [base, surface]);
    final container = isDark ? palette.surface1 : palette.surface0;
    return _build(
      ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: _on(primary),
        primaryContainer: container,
        onPrimaryContainer: text,
        secondary: palette.pink,
        onSecondary: _on(palette.pink),
        secondaryContainer: container,
        onSecondaryContainer: text,
        tertiary: palette.teal,
        onTertiary: _on(palette.teal),
        error: palette.red,
        onError: _on(palette.red),
        surface: base,
        onSurface: text,
        onSurfaceVariant: palette.subtext1,
        surfaceContainerLowest: isDark ? crust : Colors.white,
        surfaceContainerLow: isDark ? palette.mantle : base,
        surfaceContainer: surface,
        surfaceContainerHigh: surface,
        surfaceContainerHighest: isDark ? palette.surface1 : crust,
        outline: palette.overlay0,
        outlineVariant: isDark ? palette.surface2 : palette.surface1,
        inverseSurface: text,
        onInverseSurface: base,
        // For buttons of messages, which are on the color of the text.
        inversePrimary: readable(primary, base, [text]),
        surfaceTint: Colors.transparent,
      ),
      PriorityColors(
        a: palette.red,
        b: palette.peach,
        c: palette.green,
        d: palette.blue,
        other: palette.overlay0,
      ),
    );
  }

  static Color _on(Color color) => contrast(color, Colors.white) >= minContrast
      ? Colors.white
      : Palette.mocha.crust;

  /// The contrast of two colors, from 1 to 21, as in WCAG.
  static double contrast(Color a, Color b) {
    final (first, second) = (a.computeLuminance(), b.computeLuminance());
    final (light, dark) = first > second ? (first, second) : (second, first);
    return (light + 0.05) / (dark + 0.05);
  }

  /// Moves [color] to [text] until it can be read on all [backgrounds].
  static Color readable(Color color, Color text, List<Color> backgrounds) {
    for (var part = 0.0; part < 1; part += 0.05) {
      final mixed = Color.lerp(color, text, part)!;
      if (backgrounds.every((e) => contrast(mixed, e) >= minContrast)) {
        return mixed;
      }
    }
    return text;
  }

  static ThemeData _build(ColorScheme scheme, PriorityColors priorities) {
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [priorities],
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(borderRadius: cardRadius),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: rounded),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: rounded),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        // Fields can be on cards and must be visible there too.
        fillColor: scheme.surfaceContainerHighest,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        // Unlike an outline, keeps the label inside of the field.
        border: UnderlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        highlightElevation: 0,
        hoverElevation: 0,
        focusElevation: 0,
        shape: rounded,
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: rounded,
      ),
    );
  }
}

/// Corners of cards.
const cardRadius = BorderRadius.all(Radius.circular(20));

/// Keeps a hint in the center of a field that has no label.
const InputBorder searchBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(16)),
  borderSide: BorderSide.none,
);

/// Colors of priorities, which [ColorScheme] does not have.
class PriorityColors extends ThemeExtension<PriorityColors> {
  final Color a;
  final Color b;
  final Color c;
  final Color d;
  final Color other;

  const PriorityColors({
    required this.a,
    required this.b,
    required this.c,
    required this.d,
    required this.other,
  });

  static PriorityColors of(BuildContext context) =>
      Theme.of(context).extension<PriorityColors>()!;

  Color colorOf(Priority priority) => switch (priority) {
    Priority.A => a,
    Priority.B => b,
    Priority.C => c,
    Priority.D => d,
    _ => other,
  };

  @override
  PriorityColors copyWith({
    Color? a,
    Color? b,
    Color? c,
    Color? d,
    Color? other,
  }) => PriorityColors(
    a: a ?? this.a,
    b: b ?? this.b,
    c: c ?? this.c,
    d: d ?? this.d,
    other: other ?? this.other,
  );

  @override
  PriorityColors lerp(PriorityColors? other, double t) => other == null
      ? this
      : PriorityColors(
          a: Color.lerp(a, other.a, t)!,
          b: Color.lerp(b, other.b, t)!,
          c: Color.lerp(c, other.c, t)!,
          d: Color.lerp(d, other.d, t)!,
          other: Color.lerp(this.other, other.other, t)!,
        );
}
