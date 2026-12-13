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
  /// "Midnight": deep midnight-navy layers tuned for night driving. Low
  /// glare, and blends with head-unit bezels. Spec tokens: bg #060A12,
  /// s1 #0B111C, s2 #111A28, s3 #182335, line #22304A.
  ///
  /// Spec §3.1 → roles (both palettes): bg = [SurfacePalette.surface],
  /// s1 (rail, side panels) = `containerLow`, s2 (panels, tiles, cards,
  /// settings rows) = `container`, s3 (inputs, buttons, chips, segment
  /// tracks) = `containerHigh`, line = `outlineVariant`, tx = `onSurface`,
  /// tx2 = `onSurfaceVariant`.
  static const automotive = SurfacePalette(
    surface: Color(0xFF060A12),
    containerLowest: Color(0xFF03060B),
    containerLow: Color(0xFF0B111C),
    container: Color(0xFF111A28),
    containerHigh: Color(0xFF182335),
    containerHighest: Color(0xFF203047),
    onSurface: Color(0xFFE8EEF7),
    onSurfaceVariant: Color(0xFF8A9AB3),
    outline: Color(0xFF34476A),
    outlineVariant: Color(0xFF22304A),
  );

  /// "Graphite": neutral charcoal for drivers who prefer less blue.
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

  /// "Daylight": white panels on a light grey page. Spec tokens: bg #EEF2F7,
  /// s1 #F7F9FC, s2 #FFFFFF, s3 #E6EBF2, line #D3DBE6.
  static const light = SurfacePalette(
    surface: Color(0xFFEEF2F7),
    containerLowest: Color(0xFFFFFFFF),
    containerLow: Color(0xFFF7F9FC),
    container: Color(0xFFFFFFFF),
    containerHigh: Color(0xFFE6EBF2),
    containerHighest: Color(0xFFDCE2EA),
    onSurface: Color(0xFF0E1620),
    onSurfaceVariant: Color(0xFF5A6778),
    outline: Color(0xFF8A94A3),
    outlineVariant: Color(0xFFD3DBE6),
  );

  /// Ion on Daylight surfaces (spec §3.1 `ion`, day column). Night Ion is
  /// the accent itself, `AccentColorOption.cyan`.
  static const ionDay = Color(0xFF0096C7);

  // Status colors (vehicle warnings, connectivity state, etc.).
  static const success = Color(0xFF3DDC84);
  static const warning = Color(0xFFFFB300);
  static const danger = Color(0xFFFF4D57);
  static const info = Color(0xFF4DA3FF);

  // Daylight status colours (spec §3.1 "darker variants for contrast"):
  // mockup v5's day pill hues (#1FAA5E, #B87800, #D6303A) darkened just
  // enough to reach 4.5:1 on white (s2).
  static const successDay = Color(0xFF19874B);
  static const warningDay = Color(0xFFA16900);
  static const dangerDay = Color(0xFFD0303C);

  /// Dark ink on light accent fills (mockup `.seg .on` and the switch
  /// thumb: #00141C). The theme picks it or white, whichever reads better.
  static const onAccentInk = Color(0xFF00141C);

  /// The VELTRIX mark's chevron: Ion at full brightness in every theme
  /// (mockup symbol `#mark`, stroke #00D1FF).
  static const brandMark = Color(0xFF00D1FF);

  /// Daylight panels' soft shadow (mockup `.day .panel`:
  /// `box-shadow: 0 6px 20px #1a2a4012`). Night panels have none.
  static const panelShadowDay = Color(0x121A2A40);

  /// Home map streets at night (mockup 02: mid-blue lines on midnight).
  static const mapRoad = Color(0xFF2C6298);

  /// Home map streets by day (mockup 03: #9DB9D8 lines on near-white).
  static const mapRoadDay = Color(0xFF9DB9D8);
}
