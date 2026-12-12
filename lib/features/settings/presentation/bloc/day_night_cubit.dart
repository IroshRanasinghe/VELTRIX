import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/platform/platform_capabilities.dart';
import '../../../../shared/models/theme_options.dart';
import '../../../dashboard/domain/entities/location_fix.dart';
import '../../../dashboard/domain/repositories/location_repository.dart';
import '../../domain/services/solar_calculator.dart';
import 'theme_cubit.dart';

/// What the current day/night decision is based on.
enum DayNightBasis {
  /// Sunrise and sunset at the last known position.
  sun,

  /// No position yet: day from 06:00 to 18:00 local time.
  clockFallback,

  /// Always day or Always night.
  fixed,

  /// Stored preferences haven't loaded yet: night (the night style), so the
  /// startup screen never flashes the day theme.
  pending,
}

final class DayNightState extends Equatable {
  const DayNightState({
    required this.isDay,
    required this.basis,
    this.nextChange,
    this.carSignalUnavailable = false,
  });

  final bool isDay;

  /// What [isDay] was actually decided from.
  final DayNightBasis basis;

  /// "Follow car" is chosen but this unit can't read the car's light
  /// signal, so Auto's rules ([basis] `sun` or `clockFallback`) apply.
  final bool carSignalUnavailable;

  /// When [isDay] next flips, or `null` when it is fixed or unknown (polar
  /// day or night).
  final DateTime? nextChange;

  @override
  List<Object?> get props => [isDay, basis, nextChange, carSignalUnavailable];
}

/// Decides whether the app shows its day theme, from the day/night setting,
/// the sun at the last known position, or the clock when there has never
/// been a fix. App-wide: provided above the router in `VeltrixApp`.
///
/// Losing the position keeps deciding from the last known one, so the theme
/// never jumps to the clock fallback mid-drive.
@injectable
class DayNightCubit extends Cubit<DayNightState> {
  DayNightCubit(
    this._theme,
    this._location,
    this._platform, {
    @ignoreParam DateTime Function() now = DateTime.now,
  }) : _now = now,
       super(const DayNightState(isDay: false, basis: DayNightBasis.pending));

  final ThemeCubit _theme;
  final LocationRepository _location;
  final PlatformCapabilities _platform;
  final DateTime Function() _now;

  StreamSubscription<DayNightMode>? _preferences;
  StreamSubscription<LocationFix>? _fixes;
  Timer? _ticker;
  LocationFix? _lastFix;
  bool _checkingLocation = false;

  /// Decides once stored preferences have loaded (night until then), then
  /// re-decides every minute, on a preference change and on every fix.
  Future<void> start() async {
    if (_preferences != null) return;
    _preferences = _theme.stream.map((p) => p.dayNight).distinct().listen((_) {
      _decide();
      unawaited(_syncLocation());
    });
    _decide();
    _scheduleTick();
    await _syncLocation();
  }

  bool get _usesSun => switch (_theme.state.dayNight) {
    DayNightMode.auto || DayNightMode.followCar => true,
    DayNightMode.alwaysDay || DayNightMode.alwaysNight => false,
  };

  /// Listens for fixes while the sun matters. Never prompts for permission:
  /// without access, the clock fallback applies until access is granted
  /// (re-checked every minute).
  Future<void> _syncLocation() async {
    if (!_usesSun) {
      await _fixes?.cancel();
      _fixes = null;
      return;
    }
    if (_fixes != null || _checkingLocation) return;
    _checkingLocation = true;
    LocationAvailability availability;
    try {
      availability = await _location.availability();
    } on Object {
      // Treated as unavailable: the clock fallback applies and the next tick
      // asks again.
      return;
    } finally {
      _checkingLocation = false;
    }
    if (isClosed || _fixes != null || !_usesSun) return;
    if (availability != LocationAvailability.available) return;
    _fixes = _location.watch().listen(
      (fix) {
        _lastFix = fix;
        _decide();
      },
      onError: (Object _) => _dropFixes(),
      onDone: _dropFixes,
    );
  }

  /// The fix stream failed or ended. Keeps the last fix (so the decision
  /// stays sun-based); the next tick re-checks access and listens again.
  void _dropFixes() {
    unawaited(_fixes?.cancel());
    _fixes = null;
  }

  void _scheduleTick() {
    final now = _now();
    final untilNextMinute =
        const Duration(minutes: 1) - Duration(seconds: now.second, milliseconds: now.millisecond);
    _ticker = Timer(untilNextMinute, () {
      if (isClosed) return;
      _decide();
      unawaited(_syncLocation());
      _scheduleTick();
    });
  }

  void _decide() {
    if (isClosed || !_theme.isLoaded) return;
    final mode = _theme.state.dayNight;
    switch (mode) {
      case DayNightMode.alwaysDay:
        emit(const DayNightState(isDay: true, basis: DayNightBasis.fixed));
      case DayNightMode.alwaysNight:
        emit(const DayNightState(isDay: false, basis: DayNightBasis.fixed));
      case DayNightMode.auto || DayNightMode.followCar:
        final carUnavailable = mode == DayNightMode.followCar && !_platform.canReadCarIllumination;
        final now = _now();
        final fix = _lastFix;
        if (fix != null) {
          final sun = daylightAt(latitude: fix.latitude, longitude: fix.longitude, utc: now);
          emit(
            DayNightState(
              isDay: sun.isDay,
              basis: DayNightBasis.sun,
              nextChange: sun.nextChange,
              carSignalUnavailable: carUnavailable,
            ),
          );
        } else {
          emit(
            DayNightState(
              isDay: now.hour >= 6 && now.hour < 18,
              basis: DayNightBasis.clockFallback,
              nextChange: _nextClockChange(now),
              carSignalUnavailable: carUnavailable,
            ),
          );
        }
    }
  }

  /// The next 06:00 or 18:00 in [now]'s time zone.
  static DateTime _nextClockChange(DateTime now) {
    DateTime at(int dayOffset, int hour) => now.copyWith(
      day: now.day + dayOffset,
      hour: hour,
      minute: 0,
      second: 0,
      millisecond: 0,
      microsecond: 0,
    );
    if (now.hour < 6) return at(0, 6);
    if (now.hour < 18) return at(0, 18);
    return at(1, 6);
  }

  @override
  Future<void> close() async {
    _ticker?.cancel();
    await _preferences?.cancel();
    await _fixes?.cancel();
    return super.close();
  }
}
