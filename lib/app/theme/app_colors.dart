import 'package:flutter/material.dart';

/// Neutral surface palettes per theme mode. Accent colors are user
/// configurable (see `AccentColorOption`); everything else is fixed here.
@immutable
class SurfacePalette {
  const SurfacePalette({
    required this.surface,
    required this.containerLowest,
    required this.containerLow,
    required this.container,
    required this.containerHigh,
    required this.containerHighest,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
  });

  final Color surface;
  final Color containerLowest;
  final Color containerLow;
  final Color container;
  final Color containerHigh;
  final Color containerHighest;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
}

abstract final class AppColors {
  /// Near-black with a cool tint: minimises glare at night and blends with
  /// dashboard bezels on head units.
  static const automotive = SurfacePalette(
    surface: Color(0xFF05070A),
    containerLowest: Color(0xFF000000),
    containerLow: Color(0xFF0B0F14),
    container: Color(0xFF111720),
    containerHigh: Color(0xFF18202A),
    containerHighest: Color(0xFF212B37),
    onSurface: Color(0xFFE8EEF5),
    onSurfaceVariant: Color(0xFF93A1B2),
    outline: Color(0xFF3A4757),
    outlineVariant: Color(0xFF222C38),
  );

  static const dark = SurfacePalette(
    surface: Color(0xFF121316),
    containerLowest: Color(0xFF0D0E10),
    containerLow: Color(0xFF1A1C20),
    container: Color(0xFF1F2226),
    containerHigh: Color(0xFF292C31),
    containerHighest: Color(0xFF33373D),
    onSurface: Color(0xFFE3E5E9),
    onSurfaceVariant: Color(0xFFA9AEB7),
    outline: Color(0xFF5A606A),
    outlineVariant: Color(0xFF3A3F47),
  );

  static const light = SurfacePalette(
    surface: Color(0xFFF5F7FA),
    containerLowest: Color(0xFFFFFFFF),
    containerLow: Color(0xFFFFFFFF),
    container: Color(0xFFEEF1F5),
    containerHigh: Color(0xFFE6EAF0),
    containerHighest: Color(0xFFDDE2EA),
    onSurface: Color(0xFF11151A),
    onSurfaceVariant: Color(0xFF4E5866),
    outline: Color(0xFF8A94A3),
    outlineVariant: Color(0xFFC9D0DA),
  );

  // Status colors (vehicle warnings, connectivity state, etc.).
  static const success = Color(0xFF3DDC84);
  static const warning = Color(0xFFFFB300);
  static const danger = Color(0xFFFF4D57);
  static const info = Color(0xFF4DA3FF);
}
