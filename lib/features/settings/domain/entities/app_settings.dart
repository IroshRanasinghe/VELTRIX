import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../shared/models/dashboard_layout.dart';
import '../../../../shared/models/theme_options.dart';

part 'app_settings.freezed.dart';
part 'app_settings.g.dart';

// Preference entities are JSON-serializable directly. They are local-only
// and owned by this app, so a parallel DTO layer would duplicate every field
// for no benefit. Introduce data/models DTOs when a remote API shape differs.
//
// Every field has a default and unknown enum values fall back, so stored
// data from older/newer app versions always deserializes.

@freezed
abstract class ThemePreferences with _$ThemePreferences {
  const factory ThemePreferences({
    @JsonKey(unknownEnumValue: AppThemeMode.automotive)
    @Default(AppThemeMode.automotive)
    AppThemeMode mode,
    @JsonKey(unknownEnumValue: AccentColorOption.cyan)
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

    /// Modules pinned to the navigation rail / bottom bar, by
    /// `FeatureDestination` name, in order. `null` means the default dock.
    /// Home and Settings are always present and are not stored here.
    List<String>? dock,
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
    @Default(true) bool hapticFeedback,
  }) = _UiPreferences;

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

    /// BCP-47 tag, `null` follows the system locale.
    String? localeTag,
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
