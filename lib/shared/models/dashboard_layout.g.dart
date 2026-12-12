// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_layout.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DashboardWidgetPlacement _$DashboardWidgetPlacementFromJson(Map<String, dynamic> json) =>
    _DashboardWidgetPlacement(
      kind: $enumDecodeNullable(
        _$DashboardWidgetKindEnumMap,
        json['kind'],
        unknownValue: JsonKey.nullForUndefinedEnumValue,
      ),
      size:
          $enumDecodeNullable(
            _$DashboardWidgetSizeEnumMap,
            json['size'],
            unknownValue: DashboardWidgetSize.small,
          ) ??
          DashboardWidgetSize.small,
    );

Map<String, dynamic> _$DashboardWidgetPlacementToJson(_DashboardWidgetPlacement instance) =>
    <String, dynamic>{
      'kind': ?_$DashboardWidgetKindEnumMap[instance.kind],
      'size': _$DashboardWidgetSizeEnumMap[instance.size]!,
    };

const _$DashboardWidgetKindEnumMap = {
  DashboardWidgetKind.clock: 'clock',
  DashboardWidgetKind.weather: 'weather',
  DashboardWidgetKind.speedometer: 'speedometer',
  DashboardWidgetKind.compass: 'compass',
  DashboardWidgetKind.vehicle: 'vehicle',
  DashboardWidgetKind.favorites: 'favorites',
  DashboardWidgetKind.media: 'media',
  DashboardWidgetKind.navigation: 'navigation',
  DashboardWidgetKind.battery: 'battery',
};

const _$DashboardWidgetSizeEnumMap = {
  DashboardWidgetSize.small: 'small',
  DashboardWidgetSize.wide: 'wide',
  DashboardWidgetSize.tall: 'tall',
  DashboardWidgetSize.large: 'large',
};
