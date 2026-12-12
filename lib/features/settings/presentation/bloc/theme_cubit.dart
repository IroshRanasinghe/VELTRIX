import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/utils/result.dart';
import '../../../../shared/models/theme_options.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

/// App-wide theme state. Provided at the root of the widget tree.
///
/// Starts with defaults (automotive + cyan) so the first frame renders
/// immediately; startup then [apply]s the persisted preferences.
@lazySingleton
class ThemeCubit extends Cubit<ThemePreferences> {
  ThemeCubit(this._repository) : super(const ThemePreferences());

  final SettingsRepository _repository;
  bool _loaded = false;

  /// True once the stored preferences were applied (or the user changed
  /// one). Before that the state is only the first-frame default.
  bool get isLoaded => _loaded;

  /// Applies already-persisted preferences without writing them back.
  void apply(ThemePreferences preferences) {
    _loaded = true;
    emit(preferences);
  }

  Future<Result<void>> setMode(AppThemeMode mode) => _update(state.copyWith(mode: mode));

  Future<Result<void>> setDayNight(DayNightMode dayNight) =>
      _update(state.copyWith(dayNight: dayNight));

  /// "Match my car": the accent follows the saved vehicle's paint.
  Future<Result<void>> setMatchVehicle(bool matchVehicle) =>
      _update(state.copyWith(matchVehicle: matchVehicle));

  /// Picks a fixed accent, which turns "Match my car" off.
  Future<Result<void>> setAccent(AccentColorOption accent) =>
      _update(state.copyWith(accent: accent, matchVehicle: false));

  /// Applies immediately for responsive UI, then persists. A failed write
  /// keeps the in-memory change and is returned for the caller to surface.
  Future<Result<void>> _update(ThemePreferences next) async {
    if (next == state) return const Success(null);
    _loaded = true;
    emit(next);
    return _repository.saveTheme(next);
  }
}
