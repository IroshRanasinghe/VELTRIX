import 'package:flutter/widgets.dart';

import 'breakpoints.dart';

/// Snapshot of the space available to a layout, independent of platform.
///
/// Build it from layout constraints ([ResponsiveBuilder]) rather than the
/// whole screen where possible, so split-screen, multi-window and desktop
/// resizing are handled correctly.
@immutable
class ScreenInfo {
  ScreenInfo({required this.size, this.devicePixelRatio = 1.0})
    : widthClass = Breakpoints.widthClassOf(size.width),
      heightClass = Breakpoints.heightClassOf(size.height);

  factory ScreenInfo.of(BuildContext context) => ScreenInfo(
    size: MediaQuery.sizeOf(context),
    devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
  );

  final Size size;
  final double devicePixelRatio;
  final WindowSizeClass widthClass;
  final WindowHeightClass heightClass;

  double get width => size.width;
  double get height => size.height;
  double get shortestSide => size.shortestSide;

  /// Width ÷ height. Guarded against zero height during window minimise.
  double get aspectRatio => size.height == 0 ? 0 : size.width / size.height;

  Orientation get orientation =>
      size.width > size.height ? Orientation.landscape : Orientation.portrait;
  bool get isLandscape => orientation == Orientation.landscape;
  bool get isPortrait => orientation == Orientation.portrait;

  /// Ultra-wide panels such as 1920×720 or 1280×480 head units (≥ 2:1).
  bool get isUltraWide => aspectRatio >= 2.0;

  /// Wide-but-short surfaces where vertical stacking would overflow:
  /// favour horizontal layouts and avoid tall headers.
  bool get isShortLandscape => isLandscape && heightClass == WindowHeightClass.compact;

  bool isAtLeast(WindowSizeClass sizeClass) => widthClass >= sizeClass;

  /// Horizontal page gutter that grows with available width.
  double get pageGutter => switch (widthClass) {
    WindowSizeClass.compact => 16,
    WindowSizeClass.medium => 24,
    WindowSizeClass.expanded => 32,
    WindowSizeClass.large => 40,
    WindowSizeClass.extraLarge => 48,
  };

  /// Readable max content width, so large monitors get a composed layout
  /// rather than a stretched phone layout. `null` means use the full width.
  double? get maxContentWidth => switch (widthClass) {
    WindowSizeClass.large => 1400,
    WindowSizeClass.extraLarge => 1760,
    _ => null,
  };

  /// Column count for a grid filling this [width] whose tiles should be at
  /// least [minTileWidth] wide. Use the [ScreenInfo] of the grid's own
  /// constraints (via `ResponsiveBuilder`), not the whole window.
  int gridColumns({required double minTileWidth, int min = 1, int max = 8, double spacing = 0}) {
    final columns = ((width + spacing) / (minTileWidth + spacing)).floor();
    return columns.clamp(min, max);
  }

  @override
  bool operator ==(Object other) =>
      other is ScreenInfo && other.size == size && other.devicePixelRatio == devicePixelRatio;

  @override
  int get hashCode => Object.hash(size, devicePixelRatio);

  @override
  String toString() =>
      'ScreenInfo(${size.width.toStringAsFixed(0)}×${size.height.toStringAsFixed(0)}, '
      '${widthClass.name}/${heightClass.name}, ${orientation.name})';
}
