import 'package:flutter/material.dart';

/// Type scale tuned for glanceability: slightly larger body/label sizes than
/// the Material defaults and tabular figures on display styles so clocks
/// and speed readouts don't jitter.
abstract final class AppTypography {
  /// Set once a brand font is added to `assets/fonts` and declared in
  /// `pubspec.yaml`. `null` uses the platform default.
  static const String? fontFamily = null;

  /// Condensed display face for large numerals: speed, clock, trip.
  /// Barlow Condensed (SIL OFL 1.1), bundled in `assets/fonts`.
  static const String displayFontFamily = 'BarlowCondensed';

  /// Large numeric readout in the display face, with tabular figures so
  /// changing values do not jitter.
  static TextStyle numeral({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1,
  }) => TextStyle(
    fontFamily: displayFontFamily,
    fontSize: fontSize,
    fontWeight: fontWeight,
    height: height,
    color: color,
    letterSpacing: fontSize * -0.01,
    fontFeatures: _tabular,
  );

  static const _tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(Color color, Color mutedColor) => TextTheme(
    displayLarge: const TextStyle(
      fontSize: 64,
      fontWeight: FontWeight.w300,
      height: 1.1,
      letterSpacing: -1,
      fontFeatures: _tabular,
    ),
    displayMedium: const TextStyle(
      fontSize: 52,
      fontWeight: FontWeight.w300,
      height: 1.1,
      fontFeatures: _tabular,
    ),
    displaySmall: const TextStyle(
      fontSize: 40,
      fontWeight: FontWeight.w400,
      height: 1.15,
      fontFeatures: _tabular,
    ),
    headlineLarge: const TextStyle(fontSize: 34, fontWeight: FontWeight.w600, height: 1.2),
    headlineMedium: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600, height: 1.2),
    headlineSmall: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, height: 1.25),
    titleLarge: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, height: 1.3),
    titleMedium: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.35,
      letterSpacing: 0.1,
    ),
    titleSmall: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.4,
      letterSpacing: 0.1,
    ),
    bodyLarge: const TextStyle(fontSize: 18, fontWeight: FontWeight.w400, height: 1.45),
    bodyMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.45),
    bodySmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.4, color: mutedColor),
    labelLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.3),
    labelMedium: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.4),
    labelSmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      color: mutedColor,
    ),
  ).apply(fontFamily: fontFamily, bodyColor: color, displayColor: color);
}
