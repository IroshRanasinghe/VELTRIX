import '../../../../shared/models/dashboard_layout.dart';

/// Which sizes each widget supports, and the layout used until the user
/// customizes it. Pure Dart: presentation adds labels and icons.
abstract final class DashboardCatalog {
  static const Map<DashboardWidgetKind, List<DashboardWidgetSize>> allowedSizes = {
    DashboardWidgetKind.clock: [
      DashboardWidgetSize.small,
      DashboardWidgetSize.wide,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.weather: [
      DashboardWidgetSize.small,
      DashboardWidgetSize.wide,
      DashboardWidgetSize.tall,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.speedometer: [
      DashboardWidgetSize.small,
      DashboardWidgetSize.tall,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.compass: [
      DashboardWidgetSize.small,
      DashboardWidgetSize.tall,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.vehicle: [
      DashboardWidgetSize.small,
      DashboardWidgetSize.wide,
      DashboardWidgetSize.tall,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.favorites: [
      DashboardWidgetSize.wide,
      DashboardWidgetSize.tall,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.media: [
      DashboardWidgetSize.small,
      DashboardWidgetSize.wide,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.navigation: [DashboardWidgetSize.small, DashboardWidgetSize.wide],
    DashboardWidgetKind.battery: [DashboardWidgetSize.small, DashboardWidgetSize.wide],
  };

  /// Designed for a 4-column grid (tablets, most head units); the packer
  /// reflows it for 2 and 6 columns.
  static const List<DashboardWidgetPlacement> defaultLayout = [
    DashboardWidgetPlacement(
      kind: DashboardWidgetKind.speedometer,
      size: DashboardWidgetSize.large,
    ),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.clock, size: DashboardWidgetSize.wide),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.weather),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.compass),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.media, size: DashboardWidgetSize.wide),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.navigation),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.battery),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.favorites, size: DashboardWidgetSize.wide),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.vehicle, size: DashboardWidgetSize.wide),
  ];

  /// Default for 6-column grids (wide head units, laptops, desktops): the
  /// clock grows to large so the layout fills exactly three rows.
  static const List<DashboardWidgetPlacement> defaultWideLayout = [
    DashboardWidgetPlacement(
      kind: DashboardWidgetKind.speedometer,
      size: DashboardWidgetSize.large,
    ),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.clock, size: DashboardWidgetSize.large),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.weather),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.compass),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.media, size: DashboardWidgetSize.wide),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.navigation),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.battery),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.favorites, size: DashboardWidgetSize.wide),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.vehicle, size: DashboardWidgetSize.wide),
  ];

  /// The default layout that fills a grid of [columns] without gaps.
  static List<DashboardWidgetPlacement> defaultLayoutFor(int columns) =>
      columns >= 6 ? defaultWideLayout : defaultLayout;

  /// Built-in module shortcuts shown until the user picks favorites.
  static const List<String> defaultFavorites = [
    'module:navigation',
    'module:media',
    'module:connectivity',
    'module:voiceAssistant',
    'module:apps',
    'module:vehicle',
  ];

  static List<DashboardWidgetSize> sizesOf(DashboardWidgetKind kind) => allowedSizes[kind]!;

  static DashboardWidgetSize defaultSizeOf(DashboardWidgetKind kind) => defaultLayout
      .firstWhere((p) => p.kind == kind, orElse: () => DashboardWidgetPlacement(kind: kind))
      .size;

  /// The next allowed size after [current], wrapping around.
  static DashboardWidgetSize nextSize(DashboardWidgetKind kind, DashboardWidgetSize current) {
    final sizes = sizesOf(kind);
    final index = sizes.indexOf(current);
    return sizes[(index + 1) % sizes.length];
  }

  /// Turns stored placements into a valid layout: `null` becomes the
  /// default, unknown kinds and duplicates are dropped, and sizes a widget
  /// does not support fall back to its default size.
  static List<DashboardWidgetPlacement> normalize(List<DashboardWidgetPlacement>? stored) {
    if (stored == null) return defaultLayout;
    final seen = <DashboardWidgetKind>{};
    return [
      for (final placement in stored)
        if (placement.kind case final kind? when seen.add(kind))
          sizesOf(kind).contains(placement.size)
              ? placement
              : placement.copyWith(size: defaultSizeOf(kind)),
    ];
  }
}
