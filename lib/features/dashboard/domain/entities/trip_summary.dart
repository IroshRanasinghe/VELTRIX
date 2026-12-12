import 'package:equatable/equatable.dart';

import 'location_fix.dart';

/// Trip computer figures since the trip was last reset.
final class TripSummary extends Equatable {
  const TripSummary({
    this.distanceMeters = 0,
    this.movingTime = Duration.zero,
    this.maxSpeedMps = 0,
  });

  final double distanceMeters;
  final Duration movingTime;
  final double maxSpeedMps;

  /// Average speed while moving, in metres per second.
  double get averageSpeedMps =>
      movingTime.inMilliseconds == 0 ? 0 : distanceMeters / (movingTime.inMilliseconds / 1000);

  @override
  List<Object?> get props => [distanceMeters, movingTime, maxSpeedMps];
}

/// Accumulates a [TripSummary] from consecutive fixes while rejecting GPS
/// noise: inaccurate fixes, jitter while parked, and teleport-like jumps.
class TripComputer {
  TripComputer();

  /// Below this speed the vehicle counts as stationary (≈ 3.6 km/h).
  static const double movingThresholdMps = 1.0;

  /// Fixes less accurate than this are ignored for distance.
  static const double maxAccuracyMeters = 50;

  /// Gaps longer than this (tunnel, app paused) do not add moving time.
  static const Duration maxGap = Duration(seconds: 30);

  /// Faster than any road vehicle: treated as a position glitch.
  static const double maxPlausibleSpeedMps = 120;

  TripSummary _summary = const TripSummary();
  LocationFix? _last;

  TripSummary get summary => _summary;

  /// Speed for [fix]: the reported speed, or one derived from the previous
  /// fix when the platform reports none.
  double? speedFor(LocationFix fix) {
    if (fix.speedMps != null) return fix.speedMps;
    final last = _last;
    if (last == null) return null;
    final seconds = fix.timestamp.difference(last.timestamp).inMilliseconds / 1000;
    if (seconds <= 0) return null;
    return fix.distanceTo(last) / seconds;
  }

  /// Adds [fix] and returns the updated summary.
  TripSummary add(LocationFix fix) {
    final accuracy = fix.accuracyMeters;
    if (accuracy != null && accuracy > maxAccuracyMeters) return _summary;

    final last = _last;
    final speed = speedFor(fix) ?? 0;
    _last = fix;
    if (last == null) return _summary;

    final elapsed = fix.timestamp.difference(last.timestamp);
    if (elapsed <= Duration.zero || elapsed > maxGap) return _summary;

    final distance = fix.distanceTo(last);
    final impliedSpeed = distance / (elapsed.inMilliseconds / 1000);
    if (impliedSpeed > maxPlausibleSpeedMps || speed > maxPlausibleSpeedMps) return _summary;

    if (speed < movingThresholdMps) return _summary; // parked: ignore jitter

    _summary = TripSummary(
      distanceMeters: _summary.distanceMeters + distance,
      movingTime: _summary.movingTime + elapsed,
      maxSpeedMps: speed > _summary.maxSpeedMps ? speed : _summary.maxSpeedMps,
    );
    return _summary;
  }

  void reset() {
    _summary = const TripSummary();
    _last = null;
  }
}
