import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../shared/models/dashboard_layout.dart';
import '../../../../shared/models/theme_options.dart';
import '../../../navigation/domain/maps_app.dart';

part 'app_settings.freezed.dart';
part 'app_settings.g.dart';

// Preference entities are JSON-serializable directly. They are local-only
// and owned by this app, so a parallel DTO layer would duplicate every field
// for no benefit. Introduce data/models DTOs when a remote API shape differs.
//
// Every field has a default and unknown enum values fall back, so stored
// data from older/newer app versions always deserializes.

// Stored `mode: light` predates the day/night setting: it opens in daylight.
Object? _readDayNight(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? (json['mode'] == 'light' ? DayNightMode.alwaysDay.name : null);

// `mode` is the night style, so the legacy `light` value maps to the default.
Object? _readNightStyle(Map<dynamic, dynamic> json, String key) =>
    json[key] == 'light' ? AppThemeMode.automotive.name : json[key];

// Stored `reduceMotion: true` predates the motion level.
Object? _readMotion(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? (json['reduceMotion'] == true ? MotionLevel.reduced.name : null);

// The retired Ember accent (`orange`) loads as its nearest hue, Red.
Object? _readAccent(Map<dynamic, dynamic> json, String key) =>
    json[key] == 'orange' ? AccentColorOption.red.name : json[key];

@freezed
abstract class ThemePreferences with _$ThemePreferences {
  const factory ThemePreferences({
    /// The night style: [AppThemeMode.automotive] or [AppThemeMode.dark].
    @JsonKey(unknownEnumValue: AppThemeMode.automotive, readValue: _readNightStyle)
    @Default(AppThemeMode.automotive)
    AppThemeMode mode,
    @JsonKey(unknownEnumValue: DayNightMode.auto, readValue: _readDayNight)
    @Default(DayNightMode.auto)
    DayNightMode dayNight,
    @Default(false) bool matchVehicle,
    @JsonKey(unknownEnumValue: AccentColorOption.cyan, readValue: _readAccent)
    @Default(AccentColorOption.cyan)
    AccentColorOption accent,
  }) = _ThemePreferences;

  factory ThemePreferences.fromJson(Map<String, Object?> json) => _$ThemePreferencesFromJson(json);
}

@freezed
abstract class DashboardPreferences with _$DashboardPreferences {
  const factory DashboardPreferences({
    @Default(true) bool use24HourClock,
    @Default(false) bool showSeconds,

    /// Widgets in placement order. `null` means the default layout; an empty
    /// list is a deliberately empty dashboard.
    List<DashboardWidgetPlacement>? layout,

    /// Unused: modules the user once pinned to the navigation rail, by
    /// `FeatureDestination` name. The rail is fixed since phase 1 (Home,
    /// Maps, Music, Phone, Radio, Apps, Settings); the field stays so
    /// stored settings keep loading and saving unchanged.
    List<String>? dock,

    /// Which Home arrangement wide and short landscape screens show.
    @JsonKey(unknownEnumValue: HomeStyle.hero) @Default(HomeStyle.hero) HomeStyle homeStyle,
  }) = _DashboardPreferences;

  factory DashboardPreferences.fromJson(Map<String, Object?> json) =>
      _$DashboardPreferencesFromJson(json);
}

@freezed
abstract class UiPreferences with _$UiPreferences {
  const factory UiPreferences({
    /// Extra text scale on top of the OS setting, for distance viewing.
    @Default(1.0) double textScale,
    @Default(false) bool reduceMotion,
    @JsonKey(unknownEnumValue: MotionLevel.full, readValue: _readMotion)
    @Default(MotionLevel.full)
    MotionLevel motion,
    @JsonKey(unknownEnumValue: DisplayDensity.comfort)
    @Default(DisplayDensity.comfort)
    DisplayDensity density,
    @Default(true) bool fullScreen,
    @Default(true) bool hapticFeedback,

    /// Colours the Home gauge by real acceleration (Ion steady, amber speeding up).
    @Default(true) bool speedColouredGauge,
  }) = _UiPreferences;

  const UiPreferences._();

  /// True when animation should be cut back: [MotionLevel.reduced] or
  /// [MotionLevel.off]. The legacy `reduceMotion` flag is migrated into
  /// [motion] on load and is not read here.
  bool get reducesMotion => motion != MotionLevel.full;

  factory UiPreferences.fromJson(Map<String, Object?> json) => _$UiPreferencesFromJson(json);
}

@freezed
abstract class FavoriteAppsPreferences with _$FavoriteAppsPreferences {
  const factory FavoriteAppsPreferences({
    /// Shortcut ids in display order: `module:<name>` for built-in modules
    /// (see `FeatureDestination`) or a platform app identifier (Android
    /// package name) once the apps module can launch installed apps.
    /// Empty means the default favorites.
    @Default(<String>[]) List<String> appIds,
  }) = _FavoriteAppsPreferences;

  factory FavoriteAppsPreferences.fromJson(Map<String, Object?> json) =>
      _$FavoriteAppsPreferencesFromJson(json);
}

enum UnitSystem { metric, imperial }

@freezed
abstract class GeneralSettings with _$GeneralSettings {
  const factory GeneralSettings({
    @JsonKey(unknownEnumValue: UnitSystem.metric) @Default(UnitSystem.metric) UnitSystem units,
    @Default(true) bool keepScreenOn,
    @Default(300) int screenSaverTimeoutSeconds,
    @JsonKey(unknownEnumValue: SpeedSource.auto) @Default(SpeedSource.auto) SpeedSource speedSource,

    /// BCP-47 tag, `null` follows the system locale.
    String? localeTag,

    /// The maps app addresses and searches are handed to.
    @JsonKey(unknownEnumValue: MapsApp.googleMaps) @Default(MapsApp.googleMaps) MapsApp mapsApp,
  }) = _GeneralSettings;

  factory GeneralSettings.fromJson(Map<String, Object?> json) => _$GeneralSettingsFromJson(json);
}

/// Aggregate of every persisted preference group. Each group is stored under
/// its own key so groups evolve and fail independently.
@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    @Default(ThemePreferences()) ThemePreferences theme,
    @Default(DashboardPreferences()) DashboardPreferences dashboard,
    @Default(UiPreferences()) UiPreferences ui,
    @Default(FavoriteAppsPreferences()) FavoriteAppsPreferences favoriteApps,
    @Default(GeneralSettings()) GeneralSettings general,
  }) = _AppSettings;
}
