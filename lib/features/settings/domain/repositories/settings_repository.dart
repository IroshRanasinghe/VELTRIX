import '../../../../core/utils/result.dart';
import '../entities/app_settings.dart';

abstract interface class SettingsRepository {
  /// Loads all preference groups. A corrupted group falls back to its
  /// defaults rather than failing the whole load.
  Future<Result<AppSettings>> load();

  Future<Result<void>> saveTheme(ThemePreferences preferences);
  Future<Result<void>> saveDashboard(DashboardPreferences preferences);
  Future<Result<void>> saveUi(UiPreferences preferences);
  Future<Result<void>> saveFavoriteApps(FavoriteAppsPreferences preferences);
  Future<Result<void>> saveGeneral(GeneralSettings settings);

  /// Restores every preference group to defaults.
  Future<Result<void>> reset();
}
