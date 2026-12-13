import 'package:flutter/material.dart';

import '../../shared/models/theme_options.dart';
import 'app_colors.dart';
import 'app_semantic_colors.dart';
import 'app_tokens.dart';
import 'app_typography.dart';

/// Builds [ThemeData] for every [AppThemeMode] × accent combination.
///
/// All component themes are defined here so features get consistent
/// buttons, cards and inputs without styling widgets individually.
abstract final class AppTheme {
  static ThemeData build({
    AppThemeMode mode = AppThemeMode.automotive,
    AccentColorOption accent = AccentColorOption.cyan,

    /// Overrides [accent] with any colour, e.g. the paint for "Match my car".
    /// On the night palettes it is lightened until it reads on the surface
    /// (see [minNightAccentContrast]); day themes derive their own tone.
    int? accentArgb,

    /// Settings › Driving › Density. Compact tightens Material components;
    /// tap targets stay padded and VELTRIX's own controls keep 56 dp.
    DisplayDensity density = DisplayDensity.comfort,
  }) {
    final isLight = mode == AppThemeMode.light;
    final palette = switch (mode) {
      AppThemeMode.automotive => AppColors.automotive,
      AppThemeMode.dark => AppColors.dark,
      AppThemeMode.light => AppColors.light,
    };
    final accentColor = accentArgb == null
        ? Color(accent.argb)
        : isLight
        ? Color(accentArgb)
        : readableOn(Color(accentArgb), palette.surface);
    final scheme = _colorScheme(palette, accentColor, isLight: isLight);
    final textTheme = AppTypography.textTheme(palette.onSurface, palette.onSurfaceVariant);

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      textTheme: textTheme,
      fontFamily: AppTypography.fontFamily,
      scaffoldBackgroundColor: palette.surface,
      canvasColor: palette.surface,
      visualDensity: switch (density) {
        DisplayDensity.comfort => VisualDensity.standard,
        DisplayDensity.compact => VisualDensity.compact,
      },
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      extensions: [
        AppSemanticColors(
          success: isLight ? AppColors.successDay : AppColors.success,
          warning: isLight ? AppColors.warningDay : AppColors.warning,
          danger: isLight ? AppColors.dangerDay : AppColors.danger,
          info: AppColors.info,
          accentGlow: accentColor.withValues(alpha: isLight ? 0.18 : 0.28),
          brandMark: AppColors.brandMark,
          panelShadow: isLight ? AppColors.panelShadowDay : Colors.transparent,
          mapRoad: isLight ? AppColors.mapRoadDay : AppColors.mapRoad,
        ),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.surface,
        foregroundColor: palette.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(style: _buttonBase(textTheme)),
      elevatedButtonTheme: ElevatedButtonThemeData(style: _buttonBase(textTheme)),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _buttonBase(
          textTheme,
        ).copyWith(side: WidgetStatePropertyAll(BorderSide(color: palette.outline))),
      ),
      textButtonTheme: TextButtonThemeData(style: _buttonBase(textTheme)),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size.square(AppSpacing.minTouchTarget)),
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.container,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: palette.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.containerHigh,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: palette.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(color: scheme.error),
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: palette.onSurfaceVariant),
      ),
      listTileTheme: ListTileThemeData(
        minTileHeight: AppSpacing.minTouchTarget + AppSpacing.sm,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        iconColor: palette.onSurfaceVariant,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall,
      ),
      dividerTheme: DividerThemeData(color: palette.outlineVariant, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.containerHigh,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.containerHighest,
        contentTextStyle: textTheme.bodyMedium,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, AppSpacing.minTouchTarget)),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: palette.containerHigh,
        circularTrackColor: Colors.transparent,
      ),
    );
  }

  static ColorScheme _colorScheme(SurfacePalette palette, Color accent, {required bool isLight}) {
    final seeded = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: isLight ? Brightness.light : Brightness.dark,
    );
    // On dark surfaces the exact accent is used for brand fidelity. On light
    // surfaces Ion takes its spec day tone (§3.1), and the other accents the
    // seed-derived tone, because vivid accents (amber, green) fail contrast
    // against white.
    final isIon = accent.toARGB32() == AccentColorOption.cyan.argb;
    final primary = !isLight
        ? accent
        : isIon
        ? AppColors.ionDay
        : seeded.primary;
    // Whichever of white and the dark ink reads better on the fill (day Ion
    // takes the ink, as mockup `.seg .on` does).
    final onPrimary = _contrast(Colors.white, primary) >= _contrast(AppColors.onAccentInk, primary)
        ? Colors.white
        : AppColors.onAccentInk;

    return seeded.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      surface: palette.surface,
      onSurface: palette.onSurface,
      onSurfaceVariant: palette.onSurfaceVariant,
      surfaceContainerLowest: palette.containerLowest,
      surfaceContainerLow: palette.containerLow,
      surfaceContainer: palette.container,
      surfaceContainerHigh: palette.containerHigh,
      surfaceContainerHighest: palette.containerHighest,
      outline: palette.outline,
      outlineVariant: palette.outlineVariant,
      error: isLight ? AppColors.dangerDay : AppColors.danger,
    );
  }

  /// The accent colours text and icons a driver glances at (eyebrows,
  /// status pills, the selected rail glyph), so a custom accent must reach
  /// the WCAG text contrast on the night surface.
  static const double minNightAccentContrast = 4.5;

  /// [color] with its lightness raised (hue and saturation kept) until it
  /// reaches [minContrast] against [background]; unchanged when it already
  /// does.
  static Color readableOn(
    Color color,
    Color background, {
    double minContrast = minNightAccentContrast,
  }) {
    var hsl = HSLColor.fromColor(color);
    while (_contrast(hsl.toColor(), background) < minContrast && hsl.lightness < 1) {
      hsl = hsl.withLightness((hsl.lightness + 0.01).clamp(0.0, 1.0));
    }
    return hsl.toColor().withValues(alpha: color.a);
  }

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return la > lb ? (la + 0.05) / (lb + 0.05) : (lb + 0.05) / (la + 0.05);
  }

  static ButtonStyle _buttonBase(TextTheme textTheme) => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(88, AppSpacing.minTouchTarget)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
    ),
    shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AppRadius.mdAll)),
    textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
  );
}
