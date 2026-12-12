import '../entities/location_fix.dart';

/// Device position, speed and heading.
abstract interface class LocationRepository {
  /// Current availability. With [request], asks for permission first when
  /// it has not been permanently denied.
  Future<LocationAvailability> availability({bool request = false});

  /// Continuous fixes. Only listen once [availability] is `available`.
  /// Emits errors when the provider fails; callers should re-check
  /// availability.
  Stream<LocationFix> watch();

  /// Opens the system screen that resolves [availability] (location
  /// services or app permission). Returns `false` if it could not open.
  Future<bool> openSettings(LocationAvailability availability);
}
