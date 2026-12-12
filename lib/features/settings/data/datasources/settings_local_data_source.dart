import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/storage/key_value_store.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/app_settings.dart';

typedef _FromJson<T> = T Function(Map<String, Object?> json);

@lazySingleton
class SettingsLocalDataSource {
  const SettingsLocalDataSource(this._store, this._logger);

  final KeyValueStore _store;
  final AppLogger _logger;

  AppSettings read() => AppSettings(
    theme: _read(StorageKeys.themePreferences, ThemePreferences.fromJson, const ThemePreferences()),
    dashboard: _read(
      StorageKeys.dashboardPreferences,
      DashboardPreferences.fromJson,
      const DashboardPreferences(),
    ),
    ui: _read(StorageKeys.uiPreferences, UiPreferences.fromJson, const UiPreferences()),
    favoriteApps: _read(
      StorageKeys.favoriteApps,
      FavoriteAppsPreferences.fromJson,
      const FavoriteAppsPreferences(),
    ),
    general: _read(StorageKeys.generalSettings, GeneralSettings.fromJson, const GeneralSettings()),
  );

  Future<void> writeTheme(ThemePreferences value) =>
      _store.writeJson(StorageKeys.themePreferences, value.toJson());

  Future<void> writeDashboard(DashboardPreferences value) =>
      _store.writeJson(StorageKeys.dashboardPreferences, value.toJson());

  Future<void> writeUi(UiPreferences value) =>
      _store.writeJson(StorageKeys.uiPreferences, value.toJson());

  Future<void> writeFavoriteApps(FavoriteAppsPreferences value) =>
      _store.writeJson(StorageKeys.favoriteApps, value.toJson());

  Future<void> writeGeneral(GeneralSettings value) =>
      _store.writeJson(StorageKeys.generalSettings, value.toJson());

  Future<void> clear() async {
    for (final key in StorageKeys.preferenceKeys) {
      await _store.remove(key);
    }
  }

  T _read<T>(String key, _FromJson<T> fromJson, T fallback) {
    try {
      final json = _store.readJson(key);
      return json == null ? fallback : fromJson(json);
    } on Object catch (e, s) {
      // Corrupt or incompatible data must never block startup.
      _logger.warning('Discarding unreadable preference "$key"', e, s);
      return fallback;
    }
  }
}
