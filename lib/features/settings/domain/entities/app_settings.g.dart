// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ThemePreferences _$ThemePreferencesFromJson(Map<String, dynamic> json) => _ThemePreferences(
  mode:
      $enumDecodeNullable(
        _$AppThemeModeEnumMap,
        _readNightStyle(json, 'mode'),
        unknownValue: AppThemeMode.automotive,
      ) ??
      AppThemeMode.automotive,
  dayNight:
      $enumDecodeNullable(
        _$DayNightModeEnumMap,
        _readDayNight(json, 'dayNight'),
        unknownValue: DayNightMode.auto,
      ) ??
      DayNightMode.auto,
  matchVehicle: json['matchVehicle'] as bool? ?? false,
  accent:
      $enumDecodeNullable(
        _$AccentColorOptionEnumMap,
        json['accent'],
        unknownValue: AccentColorOption.cyan,
      ) ??
      AccentColorOption.cyan,
);

Map<String, dynamic> _$ThemePreferencesToJson(_ThemePreferences instance) => <String, dynamic>{
  'mode': _$AppThemeModeEnumMap[instance.mode]!,
  'dayNight': _$DayNightModeEnumMap[instance.dayNight]!,
  'matchVehicle': instance.matchVehicle,
  'accent': _$AccentColorOptionEnumMap[instance.accent]!,
};

const _$AppThemeModeEnumMap = {
  AppThemeMode.automotive: 'automotive',
  AppThemeMode.dark: 'dark',
  AppThemeMode.light: 'light',
};

const _$DayNightModeEnumMap = {
  DayNightMode.auto: 'auto',
  DayNightMode.followCar: 'followCar',
  DayNightMode.alwaysDay: 'alwaysDay',
  DayNightMode.alwaysNight: 'alwaysNight',
};

const _$AccentColorOptionEnumMap = {
  AccentColorOption.cyan: 'cyan',
  AccentColorOption.electricBlue: 'electricBlue',
  AccentColorOption.teal: 'teal',
  AccentColorOption.green: 'green',
  AccentColorOption.amber: 'amber',
  AccentColorOption.orange: 'orange',
  AccentColorOption.red: 'red',
  AccentColorOption.purple: 'purple',
};

_DashboardPreferences _$DashboardPreferencesFromJson(Map<String, dynamic> json) =>
    _DashboardPreferences(
      use24HourClock: json['use24HourClock'] as bool? ?? true,
      showSeconds: json['showSeconds'] as bool? ?? false,
      layout: (json['layout'] as List<dynamic>?)
          ?.map((e) => DashboardWidgetPlacement.fromJson(e as Map<String, dynamic>))
          .toList(),
      dock: (json['dock'] as List<dynamic>?)?.map((e) => e as String).toList(),
      homeStyle:
          $enumDecodeNullable(
            _$HomeStyleEnumMap,
            json['homeStyle'],
            unknownValue: HomeStyle.hero,
          ) ??
          HomeStyle.hero,
    );

Map<String, dynamic> _$DashboardPreferencesToJson(_DashboardPreferences instance) =>
    <String, dynamic>{
      'use24HourClock': instance.use24HourClock,
      'showSeconds': instance.showSeconds,
      'layout': ?instance.layout?.map((e) => e.toJson()).toList(),
      'dock': ?instance.dock,
      'homeStyle': _$HomeStyleEnumMap[instance.homeStyle]!,
    };

const _$HomeStyleEnumMap = {
  HomeStyle.hero: 'hero',
  HomeStyle.atlas: 'atlas',
  HomeStyle.cockpit: 'cockpit',
};

_UiPreferences _$UiPreferencesFromJson(Map<String, dynamic> json) => _UiPreferences(
  textScale: (json['textScale'] as num?)?.toDouble() ?? 1.0,
  reduceMotion: json['reduceMotion'] as bool? ?? false,
  motion:
      $enumDecodeNullable(
        _$MotionLevelEnumMap,
        _readMotion(json, 'motion'),
        unknownValue: MotionLevel.full,
      ) ??
      MotionLevel.full,
  density:
      $enumDecodeNullable(
        _$DisplayDensityEnumMap,
        json['density'],
        unknownValue: DisplayDensity.comfort,
      ) ??
      DisplayDensity.comfort,
  fullScreen: json['fullScreen'] as bool? ?? true,
  hapticFeedback: json['hapticFeedback'] as bool? ?? true,
  speedColouredGauge: json['speedColouredGauge'] as bool? ?? true,
);

Map<String, dynamic> _$UiPreferencesToJson(_UiPreferences instance) => <String, dynamic>{
  'textScale': instance.textScale,
  'reduceMotion': instance.reduceMotion,
  'motion': _$MotionLevelEnumMap[instance.motion]!,
  'density': _$DisplayDensityEnumMap[instance.density]!,
  'fullScreen': instance.fullScreen,
  'hapticFeedback': instance.hapticFeedback,
  'speedColouredGauge': instance.speedColouredGauge,
};

const _$MotionLevelEnumMap = {
  MotionLevel.full: 'full',
  MotionLevel.reduced: 'reduced',
  MotionLevel.off: 'off',
};

const _$DisplayDensityEnumMap = {
  DisplayDensity.comfort: 'comfort',
  DisplayDensity.compact: 'compact',
};

_FavoriteAppsPreferences _$FavoriteAppsPreferencesFromJson(Map<String, dynamic> json) =>
    _FavoriteAppsPreferences(
      appIds:
          (json['appIds'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const <String>[],
    );

Map<String, dynamic> _$FavoriteAppsPreferencesToJson(_FavoriteAppsPreferences instance) =>
    <String, dynamic>{'appIds': instance.appIds};

_GeneralSettings _$GeneralSettingsFromJson(Map<String, dynamic> json) => _GeneralSettings(
  units:
      $enumDecodeNullable(_$UnitSystemEnumMap, json['units'], unknownValue: UnitSystem.metric) ??
      UnitSystem.metric,
  keepScreenOn: json['keepScreenOn'] as bool? ?? true,
  screenSaverTimeoutSeconds: (json['screenSaverTimeoutSeconds'] as num?)?.toInt() ?? 300,
  speedSource:
      $enumDecodeNullable(
        _$SpeedSourceEnumMap,
        json['speedSource'],
        unknownValue: SpeedSource.auto,
      ) ??
      SpeedSource.auto,
  localeTag: json['localeTag'] as String?,
  mapsApp:
      $enumDecodeNullable(_$MapsAppEnumMap, json['mapsApp'], unknownValue: MapsApp.googleMaps) ??
      MapsApp.googleMaps,
);

Map<String, dynamic> _$GeneralSettingsToJson(_GeneralSettings instance) => <String, dynamic>{
  'units': _$UnitSystemEnumMap[instance.units]!,
  'keepScreenOn': instance.keepScreenOn,
  'screenSaverTimeoutSeconds': instance.screenSaverTimeoutSeconds,
  'speedSource': _$SpeedSourceEnumMap[instance.speedSource]!,
  'localeTag': ?instance.localeTag,
  'mapsApp': _$MapsAppEnumMap[instance.mapsApp]!,
};

const _$UnitSystemEnumMap = {UnitSystem.metric: 'metric', UnitSystem.imperial: 'imperial'};

const _$SpeedSourceEnumMap = {
  SpeedSource.auto: 'auto',
  SpeedSource.gps: 'gps',
  SpeedSource.carComputer: 'carComputer',
};

const _$MapsAppEnumMap = {MapsApp.googleMaps: 'googleMaps', MapsApp.waze: 'waze'};
