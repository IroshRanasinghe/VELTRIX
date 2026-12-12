import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/location_fix.dart';
import '../../domain/entities/weather_report.dart';
import '../../domain/repositories/weather_repository.dart';

enum WeatherStatus {
  /// Waiting for the first location fix.
  waitingForLocation,

  /// Location is off or denied, so there is nothing to look up.
  locationUnavailable,
  loading,
  ready,
  failed,
}

final class WeatherState extends Equatable {
  const WeatherState({this.status = WeatherStatus.waitingForLocation, this.report, this.failure});

  final WeatherStatus status;

  /// Kept through later refreshes and failures, so the widget shows the
  /// last known conditions instead of an error.
  final WeatherReport? report;
  final Failure? failure;

  @override
  List<Object?> get props => [status, report, failure];
}

/// Current weather for the vehicle's position. Refreshes every
/// [refreshInterval], or sooner after moving [refreshDistanceMeters].
@injectable
class WeatherCubit extends Cubit<WeatherState> {
  WeatherCubit(
    this._repository, {
    @ignoreParam DateTime Function() now = DateTime.now,
    @ignoreParam this.refreshInterval = const Duration(minutes: 15),
  }) : _now = now,
       super(const WeatherState());

  static const double refreshDistanceMeters = 10000;

  final WeatherRepository _repository;
  final DateTime Function() _now;
  final Duration refreshInterval;

  ({double latitude, double longitude})? _fetchedAt;
  ({double latitude, double longitude})? _latest;
  DateTime? _lastAttempt;
  Timer? _timer;
  bool _inFlight = false;

  /// Feed location fixes here. Fetches on the first fix, then only when the
  /// data is stale or the vehicle moved far enough.
  Future<void> updateLocation(double latitude, double longitude) async {
    _latest = (latitude: latitude, longitude: longitude);
    _timer ??= Timer.periodic(refreshInterval, (_) => refresh());
    if (_shouldFetch()) await refresh();
  }

  void locationUnavailable() {
    if (state.report != null) return; // keep showing the last conditions
    emit(const WeatherState(status: WeatherStatus.locationUnavailable));
  }

  Future<void> refresh() async {
    final position = _latest;
    if (position == null || _inFlight || isClosed) return;
    _inFlight = true;
    _lastAttempt = _now();
    if (state.report == null) {
      emit(WeatherState(status: WeatherStatus.loading, report: state.report));
    }
    final result = await _repository.current(
      latitude: position.latitude,
      longitude: position.longitude,
    );
    _inFlight = false;
    if (isClosed) return;
    switch (result) {
      case Success(value: final report):
        _fetchedAt = position;
        emit(WeatherState(status: WeatherStatus.ready, report: report));
      case Failed(:final failure):
        emit(
          WeatherState(
            status: state.report == null ? WeatherStatus.failed : WeatherStatus.ready,
            report: state.report,
            failure: failure,
          ),
        );
    }
  }

  bool _shouldFetch() {
    final last = _lastAttempt;
    if (last == null) return true;
    // Failed lookups retry on the next fix, at most once a minute.
    if (state.status == WeatherStatus.failed) {
      return _now().difference(last) >= const Duration(minutes: 1);
    }
    if (_now().difference(last) >= refreshInterval) return true;
    final fetched = _fetchedAt;
    final latest = _latest!;
    return fetched != null &&
        haversineMeters(fetched.latitude, fetched.longitude, latest.latitude, latest.longitude) >=
            refreshDistanceMeters;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
