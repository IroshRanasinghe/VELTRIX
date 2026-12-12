import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_local_data_source.dart';

@LazySingleton(as: SettingsRepository)
class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl(this._local);

  final SettingsLocalDataSource _local;

  @override
  Future<Result<AppSettings>> load() => _guard(() async => _local.read());

  @override
  Future<Result<void>> saveTheme(ThemePreferences preferences) =>
      _guard(() => _local.writeTheme(preferences));

  @override
  Future<Result<void>> saveDashboard(DashboardPreferences preferences) =>
      _guard(() => _local.writeDashboard(preferences));

  @override
  Future<Result<void>> saveUi(UiPreferences preferences) =>
      _guard(() => _local.writeUi(preferences));

  @override
  Future<Result<void>> saveFavoriteApps(FavoriteAppsPreferences preferences) =>
      _guard(() => _local.writeFavoriteApps(preferences));

  @override
  Future<Result<void>> saveGeneral(GeneralSettings settings) =>
      _guard(() => _local.writeGeneral(settings));

  @override
  Future<Result<void>> reset() => _guard(_local.clear);

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Success(await action());
    } on AppException catch (e) {
      return Failed(e.failure);
    } on Object catch (e) {
      return Failed(StorageFailure('Could not access preferences: $e'));
    }
  }
}
