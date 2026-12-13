import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/result.dart';
import '../../../../shared/models/theme_options.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

/// App-wide display preferences: motion, density and full screen. Provided
/// at the root (`VeltrixApp` applies motion and full screen); startup
/// [apply]s the stored values.
@lazySingleton
class UiPreferencesCubit extends Cubit<UiPreferences> {
  UiPreferencesCubit(this._repository, this._platform) : super(const UiPreferences());

  final SettingsRepository _repository;
  final PlatformCapabilities _platform;

  /// Whether full screen can hide the status and navigation bars here.
  bool get canHideSystemBars => _platform.canHideSystemBars;

  /// Whether the stored preferences have been [apply]d (or one changed):
  /// until then the state is only the defaults.
  bool get loaded => _loaded;
  bool _loaded = false;

  /// Applies already-persisted preferences without writing them back. The
  /// first call always notifies listeners, even with default values.
  void apply(UiPreferences preferences) {
    _loaded = true;
    emit(preferences);
  }

  Future<Result<void>> setMotion(MotionLevel motion) => _update(state.copyWith(motion: motion));

  Future<Result<void>> setDensity(DisplayDensity density) =>
      _update(state.copyWith(density: density));

  Future<Result<void>> setFullScreen(bool fullScreen) =>
      _update(state.copyWith(fullScreen: fullScreen));

  Future<Result<void>> setSpeedColouredGauge(bool value) =>
      _update(state.copyWith(speedColouredGauge: value));

  /// Applies immediately, then persists (as `ThemeCubit` does).
  Future<Result<void>> _update(UiPreferences next) async {
    if (next == state) return const Success(null);
    _loaded = true;
    emit(next);
    return _repository.saveUi(next);
  }
}
