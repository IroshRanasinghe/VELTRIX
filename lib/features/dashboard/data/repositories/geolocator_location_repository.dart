import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/shared_latest_stream.dart';
import '../../domain/entities/location_fix.dart';
import '../../domain/repositories/location_repository.dart';

/// [LocationRepository] backed by the platform location provider (GPS,
/// fused provider, CoreLocation, browser geolocation).
@LazySingleton(as: LocationRepository)
class GeolocatorLocationRepository implements LocationRepository {
  GeolocatorLocationRepository(this._platform, this._logger);

  final PlatformCapabilities _platform;
  final AppLogger _logger;

  /// One provider subscription for every consumer (telemetry, day/night,
  /// later the driving state); late listeners get the latest fix at once.
  late final SharedLatestStream<LocationFix> _fixes = SharedLatestStream(
    () => Geolocator.getPositionStream(locationSettings: _settings()).map(toFix),
  );

  /// Below this speed, platform headings are noise (they swing randomly
  /// while stationary), so they are dropped.
  static const double minHeadingSpeedMps = 1.5;

  @override
  Future<LocationAvailability> availability({bool request = false}) async {
    try {
      // Browsers have no "service" switch; the permission prompt covers it.
      if (!_platform.isWeb && !await Geolocator.isLocationServiceEnabled()) {
        return LocationAvailability.serviceDisabled;
      }
      var permission = await Geolocator.checkPermission();
      if (request && permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return switch (permission) {
        LocationPermission.always || LocationPermission.whileInUse => .available,
        LocationPermission.denied => .denied,
        LocationPermission.deniedForever => .deniedForever,
        LocationPermission.unableToDetermine => .unsupported,
      };
    } on MissingPluginException {
      return LocationAvailability.unsupported;
    } on PlatformException catch (e, s) {
      _logger.warning('Location availability check failed', e, s);
      return LocationAvailability.unsupported;
    }
  }

  @override
  Stream<LocationFix> watch() => _fixes.stream();

  @visibleForTesting
  static LocationFix toFix(Position p) {
    final speed = p.speed >= 0 ? p.speed : null;
    final heading = speed != null && speed >= minHeadingSpeedMps && p.heading >= 0
        ? p.heading % 360
        : null;
    return LocationFix(
      latitude: p.latitude,
      longitude: p.longitude,
      timestamp: p.timestamp,
      speedMps: speed,
      headingDegrees: heading,
      accuracyMeters: p.accuracy > 0 ? p.accuracy : null,
    );
  }

  LocationSettings _settings() {
    const accuracy = LocationAccuracy.bestForNavigation;
    if (_platform.isAndroid) {
      return AndroidSettings(accuracy: accuracy, intervalDuration: const Duration(seconds: 1));
    }
    if (_platform.isIOS || _platform.platform == TargetPlatform.macOS && !_platform.isWeb) {
      return AppleSettings(
        accuracy: accuracy,
        activityType: ActivityType.automotiveNavigation,
        pauseLocationUpdatesAutomatically: false,
      );
    }
    return const LocationSettings(accuracy: accuracy);
  }

  @override
  Future<bool> openSettings(LocationAvailability availability) async {
    try {
      return switch (availability) {
        // Available: the GPS page's "Location settings" (accuracy, mode).
        LocationAvailability.serviceDisabled ||
        LocationAvailability.available => await Geolocator.openLocationSettings(),
        LocationAvailability.denied ||
        LocationAvailability.deniedForever => await Geolocator.openAppSettings(),
        LocationAvailability.unsupported => false,
      };
    } on Object catch (e, s) {
      _logger.warning('Could not open location settings', e, s);
      return false;
    }
  }
}
