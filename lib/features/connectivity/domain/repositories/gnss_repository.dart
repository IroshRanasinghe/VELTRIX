import '../entities/satellite_signal.dart';

/// Satellites the device's GNSS receiver hears.
abstract interface class GnssRepository {
  /// Whether this platform shares satellite signals with apps at all.
  bool get isSupported;

  /// The latest satellite list, pushed by the receiver about once a second
  /// while location is in use. When the location permission is missing it
  /// sends [GnssPermissionMissing] and ends (listen again once it is
  /// granted). Emits nothing where [isSupported] is false.
  Stream<List<SatelliteSignal>> watch();
}

/// The receiver needs the precise location permission to report satellites.
final class GnssPermissionMissing implements Exception {
  const GnssPermissionMissing();

  @override
  String toString() => 'GnssPermissionMissing';
}
