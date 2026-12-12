import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Named button variants on top of the default component themes.
abstract final class AppButtonStyles {
  /// Oversized target for controls used while driving.
  static const ButtonStyle drivingLarge = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(120, 76)),
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.xxl)),
    shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AppRadius.lgAll)),
  );

  static ButtonStyle destructive(ColorScheme scheme) =>
      FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError);
}

/// Reusable panel decorations for non-[Card] surfaces (custom painters,
/// animated containers, overlays).
abstract final class AppCardStyles {
  static BoxDecoration panel(ColorScheme scheme) => BoxDecoration(
    color: scheme.surfaceContainer,
    borderRadius: AppRadius.lgAll,
    border: Border.all(color: scheme.outlineVariant),
  );

  /// Highlighted panel, e.g. the selected or active tile.
  static BoxDecoration accent(ColorScheme scheme) => BoxDecoration(
    color: scheme.surfaceContainerHigh,
    borderRadius: AppRadius.lgAll,
    border: Border.all(color: scheme.primary, width: 1.5),
    boxShadow: [
      BoxShadow(color: scheme.primary.withValues(alpha: 0.25), blurRadius: 24, spreadRadius: -4),
    ],
  );
}

/// Input variants on top of the default `InputDecorationTheme`.
abstract final class AppInputStyles {
  static InputDecoration search({String hint = 'Search'}) => InputDecoration(
    hintText: hint,
    prefixIcon: const Icon(Icons.search_rounded),
    border: const OutlineInputBorder(borderRadius: AppRadius.pillAll, borderSide: BorderSide.none),
    enabledBorder: const OutlineInputBorder(
      borderRadius: AppRadius.pillAll,
      borderSide: BorderSide.none,
    ),
  );
}
