import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/location_fix.dart';
import '../../domain/entities/trip_summary.dart';
import '../../domain/repositories/location_repository.dart';

final class TelemetryState extends Equatable {
  const TelemetryState({
    this.availability,
    this.fix,
    this.speedMps,
    this.headingDegrees,
    this.trip = const TripSummary(),
  });

  /// `null` while the first availability check runs.
  final LocationAvailability? availability;

  /// Latest accepted fix; `null` until the first one arrives.
  final LocationFix? fix;
  final double? speedMps;

  /// Last valid direction of travel. Kept while stationary, because GPS
  /// heading is only meaningful while moving.
  final double? headingDegrees;
  final TripSummary trip;

  bool get isAvailable => availability == LocationAvailability.available;
  bool get isSearching => isAvailable && fix == null;

  @override
  List<Object?> get props => [availability, fix, speedMps, headingDegrees, trip];
}

/// Speed, heading and trip computer from the device location provider.
@injectable
class TelemetryCubit extends Cubit<TelemetryState> {
  TelemetryCubit(this._repository, this._logger) : super(const TelemetryState());

  final LocationRepository _repository;
  final AppLogger _logger;
  final TripComputer _trip = TripComputer();
  StreamSubscription<LocationFix>? _subscription;

  /// Checks availability (asking for permission if needed) and starts
  /// listening when location is available.
  Future<void> start({bool requestPermission = true}) async {
    final availability = await _repository.availability(request: requestPermission);
    if (isClosed) return;
    _emitAvailability(availability);
    if (availability == LocationAvailability.available) await _listen();
  }

  /// Re-checks without prompting, e.g. when the app returns to the
  /// foreground after the user visited system settings.
  Future<void> refresh() async {
    if (state.isAvailable && _subscription != null) return;
    await start(requestPermission: false);
  }

  /// Resolves the current problem: asks again, or opens system settings
  /// when only the user can fix it there.
  Future<void> resolve() async {
    switch (state.availability) {
      case LocationAvailability.serviceDisabled || LocationAvailability.deniedForever:
        await _repository.openSettings(state.availability!);
      case LocationAvailability.unsupported:
        return;
      case _:
        await start();
    }
  }

  void resetTrip() {
    _trip.reset();
    emit(_copy(trip: const TripSummary()));
  }

  Future<void> _listen() async {
    if (_subscription != null) return;
    _subscription = _repository.watch().listen(
      _onFix,
      onError: (Object error, StackTrace stackTrace) async {
        _logger.warning('Location stream failed', error, stackTrace);
        await _subscription?.cancel();
        _subscription = null;
        if (!isClosed) await start(requestPermission: false);
      },
    );
  }

  void _onFix(LocationFix fix) {
    final speed = _trip.speedFor(fix);
    final trip = _trip.add(fix);
    emit(
      TelemetryState(
        availability: LocationAvailability.available,
        fix: fix,
        speedMps: speed,
        headingDegrees: fix.headingDegrees ?? state.headingDegrees,
        trip: trip,
      ),
    );
  }

  void _emitAvailability(LocationAvailability availability) => emit(
    TelemetryState(
      availability: availability,
      fix: availability == LocationAvailability.available ? state.fix : null,
      speedMps: availability == LocationAvailability.available ? state.speedMps : null,
      headingDegrees: state.headingDegrees,
      trip: state.trip,
    ),
  );

  TelemetryState _copy({TripSummary? trip}) => TelemetryState(
    availability: state.availability,
    fix: state.fix,
    speedMps: state.speedMps,
    headingDegrees: state.headingDegrees,
    trip: trip ?? state.trip,
  );

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
