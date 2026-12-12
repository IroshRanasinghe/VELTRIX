import 'package:freezed_annotation/freezed_annotation.dart';

part 'dashboard_layout.freezed.dart';
part 'dashboard_layout.g.dart';

/// Every widget the Home Dashboard can show.
///
/// Persisted by name: never rename a value without migrating stored layouts.
/// Kept free of Flutter imports so the settings domain can reference it.
enum DashboardWidgetKind {
  clock,
  weather,
  speedometer,
  compass,
  vehicle,
  favorites,
  media,
  navigation,
  battery,
}

/// Footprint of a widget on the dashboard grid, in cells.
enum DashboardWidgetSize {
  small(1, 1),
  wide(2, 1),
  tall(1, 2),
  large(2, 2);

  const DashboardWidgetSize(this.columnSpan, this.rowSpan);

  final int columnSpan;
  final int rowSpan;
}

/// One widget on the dashboard. Order in the layout list is the placement
/// order; the grid packs widgets densely in that order.
@freezed
abstract class DashboardWidgetPlacement with _$DashboardWidgetPlacement {
  const factory DashboardWidgetPlacement({
    /// `null` when the stored kind is unknown to this app version (written
    /// by a newer version); such entries are dropped when the layout loads.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    required DashboardWidgetKind? kind,
    @JsonKey(unknownEnumValue: DashboardWidgetSize.small)
    @Default(DashboardWidgetSize.small)
    DashboardWidgetSize size,
  }) = _DashboardWidgetPlacement;

  factory DashboardWidgetPlacement.fromJson(Map<String, Object?> json) =>
      _$DashboardWidgetPlacementFromJson(json);
}
