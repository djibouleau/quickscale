import 'package:flutter/material.dart';

/// Brand green — matches the launcher icon background.
const brandGreen = Color(0xFF2E7D6B);

/// Green top bar in both light and dark themes.
const appBarTheme = AppBarTheme(
  backgroundColor: brandGreen,
  foregroundColor: Colors.white,
  elevation: 0,
);

/// Semantic colours for weight-change indicators.
///
/// Defined explicitly rather than taken from the seed palette: "lost weight"
/// must not land on the same green as the app chrome, or the trend reads as
/// decoration instead of information. Raw `Colors.green`/`Colors.orange` were
/// the previous approach and broke in dark mode.
@immutable
class TrendColors extends ThemeExtension<TrendColors> {
  const TrendColors({
    required this.up,
    required this.upContainer,
    required this.down,
    required this.downContainer,
  });

  final Color up;
  final Color upContainer;
  final Color down;
  final Color downContainer;

  static const light = TrendColors(
    up: Color(0xFF8A4B00),
    upContainer: Color(0xFFFFDDC0),
    down: Color(0xFF0B5638),
    downContainer: Color(0xFFC5EEDA),
  );

  static const dark = TrendColors(
    up: Color(0xFFFFB877),
    upContainer: Color(0xFF4A2600),
    down: Color(0xFF8FDCB6),
    downContainer: Color(0xFF12402C),
  );

  @override
  TrendColors copyWith({
    Color? up,
    Color? upContainer,
    Color? down,
    Color? downContainer,
  }) =>
      TrendColors(
        up: up ?? this.up,
        upContainer: upContainer ?? this.upContainer,
        down: down ?? this.down,
        downContainer: downContainer ?? this.downContainer,
      );

  @override
  TrendColors lerp(ThemeExtension<TrendColors>? other, double t) {
    if (other is! TrendColors) return this;
    return TrendColors(
      up: Color.lerp(up, other.up, t)!,
      upContainer: Color.lerp(upContainer, other.upContainer, t)!,
      down: Color.lerp(down, other.down, t)!,
      downContainer: Color.lerp(downContainer, other.downContainer, t)!,
    );
  }
}

/// Bundled UI typeface. See pubspec.yaml `fonts:` and the vendored licence.
const fontFamily = 'Inter';

/// The app's light and dark themes.
ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: brandGreen,
    brightness: brightness,
  );
  final isDark = brightness == Brightness.dark;

  return ThemeData(
    colorScheme: scheme,
    brightness: brightness,
    useMaterial3: true,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: appBarTheme,

    // Surfaces, not shadows: M3 separates content with tonal fill and a
    // hairline outline rather than the Material-2 drop shadow.
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
    ),

    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.5),
      thickness: 1,
      space: 1,
    ),

    // Filled, borderless fields read as current; the M2 outlined box does not.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),

    extensions: [isDark ? TrendColors.dark : TrendColors.light],
  );
}
