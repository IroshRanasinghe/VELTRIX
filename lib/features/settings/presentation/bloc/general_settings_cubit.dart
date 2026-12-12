import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/utils/result.dart';
import '../../../../shared/models/theme_options.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

/// App-wide general settings: units and the speedometer source. Startup
/// [apply]s the stored values.
@lazySingleton
class GeneralSettingsCubit extends Cubit<GeneralSettings> {
  GeneralSettingsCubit(this._repository) : super(const GeneralSettings());

  final SettingsRepository _repository;

  /// Applies already-persisted settings without writing them back.
  void apply(GeneralSettings settings) => emit(settings);

  Future<Result<void>> setUnits(UnitSystem units) => _update(state.copyWith(units: units));

  Future<Result<void>> setSpeedSource(SpeedSource source) =>
      _update(state.copyWith(speedSource: source));

  /// Applies immediately, then persists (as `ThemeCubit` does).
  Future<Result<void>> _update(GeneralSettings next) async {
    if (next == state) return const Success(null);
    emit(next);
    return _repository.saveGeneral(next);
  }
}
