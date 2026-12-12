import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/utils/result.dart';
import '../../../../shared/models/dashboard_layout.dart';
import '../../../../shared/models/theme_options.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/entities/dashboard_catalog.dart';

part 'dashboard_state.dart';

/// Layout, edit mode and dashboard preferences.
///
/// Every change applies immediately, then persists. A failed write keeps the
/// in-memory change and is returned so the UI can tell the user.
@injectable
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._settings) : super(const DashboardState());

  final SettingsRepository _settings;
  DashboardPreferences _preferences = const DashboardPreferences();

  Future<void> load() async {
    final settings = (await _settings.load()).valueOrNull ?? const AppSettings();
    if (isClosed) return;
    _preferences = settings.dashboard;
    final favorites = settings.favoriteApps.appIds;
    emit(
      DashboardState(
        loaded: true,
        isDefaultLayout: _preferences.layout == null,
        placements: DashboardCatalog.normalize(_preferences.layout),
        favoriteIds: favorites.isEmpty ? DashboardCatalog.defaultFavorites : favorites,
        use24HourClock: _preferences.use24HourClock,
        showSeconds: _preferences.showSeconds,
        units: settings.general.units,
        dock: _preferences.dock ?? DashboardCatalog.defaultDock,
        homeStyle: _preferences.homeStyle,
      ),
    );
  }

  /// Pins [modules] (by `FeatureDestination` name, in order) to the rail.
  Future<Result<void>> setDock(List<String> modules) async {
    final dock = modules.take(DashboardCatalog.maxDockItems).toList();
    _preferences = _preferences.copyWith(dock: dock);
    emit(state.copyWith(dock: dock));
    return _settings.saveDashboard(_preferences);
  }

  Future<Result<void>> setHomeStyle(HomeStyle style) async {
    _preferences = _preferences.copyWith(homeStyle: style);
    emit(state.copyWith(homeStyle: style));
    return _settings.saveDashboard(_preferences);
  }

  void setEditing({required bool editing}) => emit(state.copyWith(editing: editing));

  // Layout edits take the list currently on screen as [from]: while the
  // default layout is showing, that depends on the grid's column count,
  // and the first edit turns exactly what the user sees into their layout.

  /// Moves [kind] to [index] in placement order (the grid reflows).
  Future<Result<void>> move(
    DashboardWidgetKind kind,
    int index, {
    List<DashboardWidgetPlacement>? from,
  }) {
    final base = from ?? state.placements;
    final placements = [...base];
    final at = placements.indexWhere((p) => p.kind == kind);
    if (at < 0) return Future.value(const Success(null));
    final placement = placements.removeAt(at);
    placements.insert(index.clamp(0, placements.length), placement);
    return _saveLayout(placements, base);
  }

  /// Switches [kind] to its next supported size.
  Future<Result<void>> cycleSize(DashboardWidgetKind kind, {List<DashboardWidgetPlacement>? from}) {
    final base = from ?? state.placements;
    return _saveLayout([
      for (final p in base)
        p.kind == kind ? p.copyWith(size: DashboardCatalog.nextSize(kind, p.size)) : p,
    ], base);
  }

  Future<Result<void>> remove(DashboardWidgetKind kind, {List<DashboardWidgetPlacement>? from}) {
    final base = from ?? state.placements;
    return _saveLayout([
      for (final p in base)
        if (p.kind != kind) p,
    ], base);
  }

  /// Adds a hidden widget at the end, at its default size.
  Future<Result<void>> add(DashboardWidgetKind kind) {
    if (!DashboardCatalog.isTile(kind) || state.placements.any((p) => p.kind == kind)) {
      return Future.value(const Success(null));
    }
    return _saveLayout([
      ...state.placements,
      DashboardWidgetPlacement(kind: kind, size: DashboardCatalog.defaultSizeOf(kind)),
    ], state.placements);
  }

  Future<Result<void>> resetLayout() async {
    _preferences = _preferences.copyWith(layout: null);
    emit(state.copyWith(isDefaultLayout: true, placements: DashboardCatalog.defaultLayout));
    return _settings.saveDashboard(_preferences);
  }

  Future<Result<void>> setUse24HourClock({required bool value}) async {
    _preferences = _preferences.copyWith(use24HourClock: value);
    emit(state.copyWith(use24HourClock: value));
    return _settings.saveDashboard(_preferences);
  }

  Future<Result<void>> setFavorites(List<String> ids) async {
    emit(state.copyWith(favoriteIds: ids));
    return _settings.saveFavoriteApps(FavoriteAppsPreferences(appIds: ids));
  }

  Future<Result<void>> _saveLayout(
    List<DashboardWidgetPlacement> placements,
    List<DashboardWidgetPlacement> base,
  ) async {
    if (listEquals(placements, base)) return const Success(null);
    _preferences = _preferences.copyWith(layout: placements);
    emit(state.copyWith(isDefaultLayout: false, placements: placements));
    return _settings.saveDashboard(_preferences);
  }
}
