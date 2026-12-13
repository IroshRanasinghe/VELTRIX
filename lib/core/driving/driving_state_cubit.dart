import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../features/dashboard/domain/entities/location_fix.dart';
import '../../features/dashboard/domain/repositories/location_repository.dart';
import 'moving_detector.dart';

final class DrivingState extends Equatable {
  const DrivingState({this.moving = false, this.speedKmh, this.hasSpeedSource = false});

  /// Derived only from a real speed source (spec §8).
  final bool moving;

  /// `null` when there is no speed source.
  final double? speedKmh;
  final bool hasSpeedSource;

  @override
  List<Object?> get props => [moving, speedKmh, hasSpeedSource];
}

/// Whether the car is moving, app-wide (provided above the router).
///
/// Phase 1: every speed source setting (auto, GPS, car computer) resolves to
/// GPS; choosing the source lands with OBD.
@lazySingleton
class DrivingStateCubit extends Cubit<DrivingState> {
  DrivingStateCubit(
    this._location, {
    @ignoreParam DateTime Function() now = DateTime.now,
    @ignoreParam this.staleAfter = const Duration(seconds: 10),
    @ignoreParam this.recheckInterval = const Duration(seconds: 10),
  }) : _now = now,
       super(const DrivingState());

  final LocationRepository _location;
  final DateTime Function() _now;

  /// A speed older than this no longer counts: the stream went quiet, so
  /// there is no speed source until it speaks again.
  final Duration staleAfter;

  /// How long to wait before asking for location again after it was
  /// denied, switched off or the check failed (two platform calls each).
  final Duration recheckInterval;

  final MovingDetector _detector = MovingDetector();
  StreamSubscription<LocationFix>? _fixes;
  Timer? _ticker;
  double? _speedKmh;
  DateTime? _speedAt;
  bool _started = false;
  bool _checking = false;

  /// No availability check before this time; `null` checks at once.
  DateTime? _nextCheckAt;

  /// Starts listening for speed and re-evaluating every second, so moving
  /// still ends after a dropped stream. Location that isn't available is
  /// asked about again only every [recheckInterval].
  Future<void> start() async {
    if (_started) return;
    _started = true;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _evaluate();
      unawaited(_listen());
    });
    await _listen();
  }

  Future<void> _listen() async {
    if (_fixes != null || _checking || isClosed) return;
    final next = _nextCheckAt;
    if (next != null && _now().isBefore(next)) return;
    _checking = true;
    LocationAvailability availability;
    try {
      availability = await _location.availability();
    } on Object {
      _nextCheckAt = _now().add(recheckInterval);
      return;
    } finally {
      _checking = false;
    }
    if (isClosed || _fixes != null) return;
    if (availability != LocationAvailability.available) {
      _nextCheckAt = _now().add(recheckInterval);
      _speedKmh = null;
      _evaluate();
      return;
    }
    _nextCheckAt = null;
    _fixes = _location.watch().listen(
      (fix) {
        final mps = fix.speedMps;
        _speedKmh = mps == null || mps < 0 ? null : mps * 3.6;
        // The fix's own time: a replayed last fix is not a fresh speed.
        _speedAt = fix.timestamp;
        _evaluate();
      },
      onError: (Object _) => _drop(),
      onDone: _drop,
    );
  }

  void _drop() {
    unawaited(_fixes?.cancel());
    _fixes = null;
    _speedKmh = null;
    _evaluate();
  }

  void _evaluate() {
    if (isClosed) return;
    final now = _now();
    final at = _speedAt;
    final speed = at == null || now.difference(at) > staleAfter ? null : _speedKmh;
    final moving = _detector.update(speed, now);
    emit(DrivingState(moving: moving, speedKmh: speed, hasSpeedSource: speed != null));
  }

  @override
  Future<void> close() async {
    _ticker?.cancel();
    await _fixes?.cancel();
    return super.close();
  }
}
