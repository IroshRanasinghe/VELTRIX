part of 'dashboard_cubit.dart';

final class DashboardState extends Equatable {
  const DashboardState({
    this.loaded = false,
    this.isDefaultLayout = true,
    this.placements = const [],
    this.favoriteIds = const [],
    this.use24HourClock = true,
    this.showSeconds = false,
    this.units = UnitSystem.metric,
    this.editing = false,
    this.dock = DashboardCatalog.defaultDock,
    this.homeStyle = HomeStyle.hero,
  });

  /// `false` until preferences are read; the grid stays empty meanwhile so
  /// the default layout never flashes before a customized one.
  final bool loaded;

  /// `true` until the user customizes the layout. The default adapts to
  /// the grid's column count (see [placementsFor]).
  final bool isDefaultLayout;

  /// Visible widgets in placement order. Every entry has a non-null kind.
  /// While [isDefaultLayout], this is the 4-column default.
  final List<DashboardWidgetPlacement> placements;

  /// What a grid of [columns] shows.
  List<DashboardWidgetPlacement> placementsFor(int columns) =>
      isDefaultLayout ? DashboardCatalog.defaultLayoutFor(columns) : placements;
  final List<String> favoriteIds;
  final bool use24HourClock;
  final bool showSeconds;
  final UnitSystem units;
  final bool editing;

  /// Modules pinned to the rail / bottom bar, by `FeatureDestination` name.
  final List<String> dock;

  /// The chosen Home arrangement (only wide and short landscape use it).
  final HomeStyle homeStyle;

  /// Tiles the user removed, which can be added back.
  List<DashboardWidgetKind> get hiddenKinds {
    final visible = {for (final p in placements) p.kind};
    return [
      for (final kind in DashboardCatalog.tileKinds)
        if (!visible.contains(kind)) kind,
    ];
  }

  DashboardState copyWith({
    bool? isDefaultLayout,
    List<DashboardWidgetPlacement>? placements,
    List<String>? favoriteIds,
    bool? use24HourClock,
    bool? editing,
    List<String>? dock,
    HomeStyle? homeStyle,
  }) => DashboardState(
    loaded: loaded,
    isDefaultLayout: isDefaultLayout ?? this.isDefaultLayout,
    placements: placements ?? this.placements,
    favoriteIds: favoriteIds ?? this.favoriteIds,
    use24HourClock: use24HourClock ?? this.use24HourClock,
    showSeconds: showSeconds,
    units: units,
    editing: editing ?? this.editing,
    dock: dock ?? this.dock,
    homeStyle: homeStyle ?? this.homeStyle,
  );

  @override
  List<Object?> get props => [
    loaded,
    isDefaultLayout,
    placements,
    favoriteIds,
    use24HourClock,
    showSeconds,
    units,
    editing,
    dock,
    homeStyle,
  ];
}
