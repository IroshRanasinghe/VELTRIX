// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ThemePreferences _$ThemePreferencesFromJson(Map<String, dynamic> json) => _ThemePreferences(
  mode:
      $enumDecodeNullable(
        _$AppThemeModeEnumMap,
        json['mode'],
        unknownValue: AppThemeMode.automotive,
      ) ??
      AppThemeMode.automotive,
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
  'accent': _$AccentColorOptionEnumMap[instance.accent]!,
};

const _$AppThemeModeEnumMap = {
  AppThemeMode.automotive: 'automotive',
  AppThemeMode.dark: 'dark',
  AppThemeMode.light: 'light',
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
    );

Map<String, dynamic> _$DashboardPreferencesToJson(_DashboardPreferences instance) =>
    <String, dynamic>{
      'use24HourClock': instance.use24HourClock,
      'showSeconds': instance.showSeconds,
      'layout': ?instance.layout?.map((e) => e.toJson()).toList(),
      'dock': ?instance.dock,
    };

_UiPreferences _$UiPreferencesFromJson(Map<String, dynamic> json) => _UiPreferences(
  textScale: (json['textScale'] as num?)?.toDouble() ?? 1.0,
  reduceMotion: json['reduceMotion'] as bool? ?? false,
  hapticFeedback: json['hapticFeedback'] as bool? ?? true,
);

Map<String, dynamic> _$UiPreferencesToJson(_UiPreferences instance) => <String, dynamic>{
  'textScale': instance.textScale,
  'reduceMotion': instance.reduceMotion,
  'hapticFeedback': instance.hapticFeedback,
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
  localeTag: json['localeTag'] as String?,
);

Map<String, dynamic> _$GeneralSettingsToJson(_GeneralSettings instance) => <String, dynamic>{
  'units': _$UnitSystemEnumMap[instance.units]!,
  'keepScreenOn': instance.keepScreenOn,
  'screenSaverTimeoutSeconds': instance.screenSaverTimeoutSeconds,
  'localeTag': ?instance.localeTag,
};

const _$UnitSystemEnumMap = {UnitSystem.metric: 'metric', UnitSystem.imperial: 'imperial'};
