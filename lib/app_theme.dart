import 'package:material_ui/material_ui.dart';
import 'package:tasukami/catppuccin.dart';
import 'package:tasukami_core/tasukami_core.dart';

/// Themes of the application. The rules are in DESIGN.md.
abstract final class AppTheme {
  static final ThemeData dark = _build(
    const ColorScheme.dark(
      primary: Mocha.mauve,
      onPrimary: Mocha.crust,
      primaryContainer: Mocha.surface1,
      onPrimaryContainer: Mocha.text,
      secondary: Mocha.pink,
      onSecondary: Mocha.crust,
      secondaryContainer: Mocha.surface1,
      onSecondaryContainer: Mocha.text,
      tertiary: Mocha.teal,
      onTertiary: Mocha.crust,
      error: Mocha.red,
      onError: Mocha.crust,
      surface: Mocha.base,
      onSurface: Mocha.text,
      onSurfaceVariant: Mocha.subtext1,
      surfaceContainerLowest: Mocha.crust,
      surfaceContainerLow: Mocha.mantle,
      surfaceContainer: Mocha.surface0,
      surfaceContainerHigh: Mocha.surface0,
      surfaceContainerHighest: Mocha.surface1,
      outline: Mocha.overlay0,
      outlineVariant: Mocha.surface2,
      inverseSurface: Mocha.text,
      onInverseSurface: Mocha.base,
      inversePrimary: Latte.mauve,
      surfaceTint: Colors.transparent,
    ),
    const PriorityColors(
      a: Mocha.red,
      b: Mocha.peach,
      c: Mocha.blue,
      other: Mocha.overlay0,
    ),
  );

  static final ThemeData light = _build(
    const ColorScheme.light(
      primary: Latte.mauve,
      onPrimary: Colors.white,
      primaryContainer: Latte.surface0,
      onPrimaryContainer: Latte.text,
      secondary: Latte.pink,
      onSecondary: Mocha.crust,
      secondaryContainer: Latte.surface0,
      onSecondaryContainer: Latte.text,
      tertiary: Latte.teal,
      onTertiary: Mocha.crust,
      error: Latte.red,
      onError: Colors.white,
      surface: Latte.base,
      onSurface: Latte.text,
      onSurfaceVariant: Latte.subtext1,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Latte.base,
      surfaceContainer: Latte.mantle,
      surfaceContainerHigh: Latte.mantle,
      surfaceContainerHighest: Latte.crust,
      outline: Latte.overlay0,
      outlineVariant: Latte.surface1,
      inverseSurface: Latte.text,
      onInverseSurface: Latte.base,
      inversePrimary: Mocha.mauve,
      surfaceTint: Colors.transparent,
    ),
    const PriorityColors(
      a: Latte.red,
      b: Latte.peach,
      c: Latte.blue,
      other: Latte.overlay0,
    ),
  );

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
  final Color other;

  const PriorityColors({
    required this.a,
    required this.b,
    required this.c,
    required this.other,
  });

  static PriorityColors of(BuildContext context) =>
      Theme.of(context).extension<PriorityColors>()!;

  Color colorOf(Priority priority) => switch (priority) {
    Priority.A => a,
    Priority.B => b,
    Priority.C => c,
    _ => other,
  };

  @override
  PriorityColors copyWith({Color? a, Color? b, Color? c, Color? other}) =>
      PriorityColors(
        a: a ?? this.a,
        b: b ?? this.b,
        c: c ?? this.c,
        other: other ?? this.other,
      );

  @override
  PriorityColors lerp(PriorityColors? other, double t) => other == null
      ? this
      : PriorityColors(
          a: Color.lerp(a, other.a, t)!,
          b: Color.lerp(b, other.b, t)!,
          c: Color.lerp(c, other.c, t)!,
          other: Color.lerp(this.other, other.other, t)!,
        );
}
