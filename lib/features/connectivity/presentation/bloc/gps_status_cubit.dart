import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/utils/app_logger.dart';
import '../../../dashboard/domain/entities/location_fix.dart';
import '../../../dashboard/domain/repositories/location_repository.dart';
import '../../domain/entities/satellite_signal.dart';
import '../../domain/repositories/gnss_repository.dart';

final class GpsStatusState extends Equatable {
  const GpsStatusState({
    required this.supported,
    this.satellites = const [],
    this.accuracyM,
    this.lastFix,
    this.speedMps,
    this.availability,
    this.gnssBlocked = false,
  });

  /// Whether the platform shares satellite signals (Android only).
  final bool supported;

  /// Satellites heard, strongest first within used, then heard-only.
  final List<SatelliteSignal> satellites;
  final double? accuracyM;

  /// When the last position arrived.
  final DateTime? lastFix;

  /// Ground speed of the last fix, when the platform reports it.
  final double? speedMps;

  /// `null` until the first check.
  final LocationAvailability? availability;

  /// The receiver won't share satellites because only approximate location
  /// is allowed ([GnssPermissionMissing]). Location itself may still work.
  final bool gnssBlocked;

  int get usedCount => satellites.where((s) => s.usedInFix).length;

  /// Strongest signal heard, in dB-Hz; `null` with none.
  double? get bestSignal =>
      satellites.isEmpty ? null : satellites.map((s) => s.cn0).reduce((a, b) => a > b ? a : b);

  GpsStatusState copyWith({
    List<SatelliteSignal>? satellites,
    LocationFix? fix,
    LocationAvailability? availability,
    bool? gnssBlocked,
  }) => GpsStatusState(
    supported: supported,
    satellites: satellites ?? this.satellites,
    accuracyM: fix == null ? accuracyM : fix.accuracyMeters,
    lastFix: fix == null ? lastFix : fix.timestamp,
    speedMps: fix == null ? speedMps : fix.speedMps,
    availability: availability ?? this.availability,
    gnssBlocked: gnssBlocked ?? this.gnssBlocked,
  );

  @override
  List<Object?> get props => [
    supported,
    satellites,
    accuracyM,
    lastFix,
    speedMps,
    availability,
    gnssBlocked,
  ];
}

/// The GPS page (mockup 12): satellites and signal in plain words.
@injectable
class GpsStatusCubit extends Cubit<GpsStatusState> {
  GpsStatusCubit(this._gnss, this._location, this._logger)
    : super(GpsStatusState(supported: _gnss.isSupported));

  final GnssRepository _gnss;
  final LocationRepository _location;
  final AppLogger _logger;
  StreamSubscription<LocationFix>? _fixes;
  StreamSubscription<List<SatelliteSignal>>? _satellites;

  /// Checks location (never asks: Home's permission flow does) and listens
  /// to fixes and satellites when it is available. Call again on resume.
  Future<void> start() async {
    final LocationAvailability availability;
    try {
      availability = await _location.availability();
    } on Object catch (e, s) {
      _logger.warning('GPS status: availability check failed', e, s);
      return;
    }
    if (isClosed) return;
    if (availability != LocationAvailability.available) {
      // Location went away: stop listening and drop the satellites, so the
      // chart never shows what the receiver heard before.
      final fixes = _fixes;
      final satellites = _satellites;
      _fixes = null;
      _satellites = null;
      await fixes?.cancel();
      await satellites?.cancel();
      if (isClosed) return;
      emit(state.copyWith(availability: availability, satellites: const []));
      return;
    }
    emit(state.copyWith(availability: availability));
    _fixes ??= _location.watch().listen(
      (fix) => emit(state.copyWith(fix: fix)),
      onError: (Object e, StackTrace s) => _logger.warning('GPS status: location failed', e, s),
      onDone: () => _fixes = null,
    );
    if (_gnss.isSupported) {
      _satellites ??= _gnss.watch().listen(
        (list) => emit(state.copyWith(satellites: sortForChart(list), gnssBlocked: false)),
        onError: (Object e, StackTrace s) {
          if (e is GnssPermissionMissing) {
            // Said on the page; listened to again on resume (start()).
            emit(state.copyWith(satellites: const [], gnssBlocked: true));
          } else {
            _logger.warning('GPS status: GNSS failed', e, s);
          }
        },
        onDone: () => _satellites = null,
      );
    }
  }

  Future<bool> openLocationSettings() =>
      _location.openSettings(state.availability ?? LocationAvailability.available);

  /// Used satellites first, then heard-only, each strongest first (the
  /// mockup's chart order).
  static List<SatelliteSignal> sortForChart(List<SatelliteSignal> satellites) =>
      [...satellites]..sort((a, b) {
        if (a.usedInFix != b.usedInFix) return a.usedInFix ? -1 : 1;
        return b.cn0.compareTo(a.cn0);
      });

  @override
  Future<void> close() async {
    await _fixes?.cancel();
    await _satellites?.cancel();
    return super.close();
  }
}
