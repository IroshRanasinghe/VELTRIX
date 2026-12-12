import '../../../../shared/models/dashboard_layout.dart';

/// Which widgets the Home tile area accepts, the sizes each supports, and
/// the layout used until the user customizes it. Pure Dart: presentation
/// adds labels and icons.
///
/// The Home hero owns clock, speed, heading, trip, vehicle and destination
/// search, and the media panel owns playback, so only the remaining kinds
/// are tiles. The hero-owned [DashboardWidgetKind] values stay in the enum
/// because older stored layouts contain them; [normalize] drops them.
abstract final class DashboardCatalog {
  static const Map<DashboardWidgetKind, List<DashboardWidgetSize>> allowedSizes = {
    DashboardWidgetKind.favorites: [
      DashboardWidgetSize.wide,
      DashboardWidgetSize.tall,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.weather: [
      DashboardWidgetSize.small,
      DashboardWidgetSize.wide,
      DashboardWidgetSize.tall,
      DashboardWidgetSize.large,
    ],
    DashboardWidgetKind.battery: [DashboardWidgetSize.small, DashboardWidgetSize.wide],
  };

  /// Kinds the tile area can show, in "Add widget" order.
  static List<DashboardWidgetKind> get tileKinds => allowedSizes.keys.toList();

  static bool isTile(DashboardWidgetKind kind) => allowedSizes.containsKey(kind);

  /// Fills the tile area's 2-column grid (2 rows) and a 4-column grid
  /// (1 row) without gaps.
  static const List<DashboardWidgetPlacement> defaultLayout = [
    DashboardWidgetPlacement(kind: DashboardWidgetKind.favorites, size: DashboardWidgetSize.wide),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.weather),
    DashboardWidgetPlacement(kind: DashboardWidgetKind.battery),
  ];

  /// The default layout for a grid of [columns]. One layout fills both
  /// grid widths the tile area uses.
  static List<DashboardWidgetPlacement> defaultLayoutFor(int columns) => defaultLayout;

  /// Built-in module shortcuts shown until the user picks favorites.
  static const List<String> defaultFavorites = [
    'module:navigation',
    'module:media',
    'module:connectivity',
    'module:voiceAssistant',
    'module:apps',
    'module:vehicle',
  ];

  /// Modules on the navigation rail / bottom bar until the user picks their
  /// own, by `FeatureDestination` name.
  static const List<String> defaultDock = [
    'media',
    'navigation',
    'apps',
    'vehicle',
    'connectivity',
  ];

  /// Most modules the dock holds besides the fixed Home and Settings, so
  /// the rail fits a 480 dp tall head unit without scrolling.
  static const int maxDockItems = 5;

  /// Sizes [kind] supports; empty for kinds that are not tiles.
  static List<DashboardWidgetSize> sizesOf(DashboardWidgetKind kind) =>
      allowedSizes[kind] ?? const [];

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
  /// default; unknown kinds, hero-owned kinds (layouts saved before the
  /// hero existed) and duplicates are dropped, keeping the rest in order;
  /// sizes a widget does not support fall back to its default size.
  static List<DashboardWidgetPlacement> normalize(List<DashboardWidgetPlacement>? stored) {
    if (stored == null) return defaultLayout;
    final seen = <DashboardWidgetKind>{};
    return [
      for (final placement in stored)
        if (placement.kind case final kind? when isTile(kind) && seen.add(kind))
          sizesOf(kind).contains(placement.size)
              ? placement
              : placement.copyWith(size: defaultSizeOf(kind)),
    ];
  }
}
