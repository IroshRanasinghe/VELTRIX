import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// Whether location data can be read on this device right now.
enum LocationAvailability {
  available,

  /// Location services (GPS) are switched off system-wide.
  serviceDisabled,

  /// The user declined; asking again may show the prompt.
  denied,

  /// The user declined permanently; only system settings can change it.
  deniedForever,

  /// No location provider on this platform or device.
  unsupported,
}

/// One position report. Speed and heading are `null` when the platform does
/// not report them or reports them as invalid.
final class LocationFix extends Equatable {
  const LocationFix({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.speedMps,
    this.headingDegrees,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final DateTime timestamp;

  /// Ground speed in metres per second.
  final double? speedMps;

  /// Direction of travel, 0–360° clockwise from true north.
  final double? headingDegrees;

  /// Horizontal accuracy radius in metres.
  final double? accuracyMeters;

  /// Great-circle distance to [other] in metres (haversine).
  double distanceTo(LocationFix other) =>
      haversineMeters(latitude, longitude, other.latitude, other.longitude);

  @override
  List<Object?> get props => [
    latitude,
    longitude,
    timestamp,
    speedMps,
    headingDegrees,
    accuracyMeters,
  ];
}

double haversineMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371000.0;
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * earthRadius * math.asin(math.min(1, math.sqrt(a)));
}
