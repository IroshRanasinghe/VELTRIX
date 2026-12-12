import 'dart:async';
import 'dart:math' as math;

import '../../../../core/utils/result.dart';
import '../../domain/entities/location_fix.dart';
import '../../domain/entities/power_status.dart';
import '../../domain/entities/weather_report.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/repositories/power_repository.dart';
import '../../domain/repositories/weather_repository.dart';

// Development-only stand-ins for device data, used when
// `AppConfig.useDemoData` is on. The UI labels everything they feed with a
// DEMO DATA badge; they are never registered in production builds.

/// Simulated drive: a loop around a fixed point with speed that rises,
/// cruises and stops, one fix per [interval].
class DemoLocationRepository implements LocationRepository {
  DemoLocationRepository({this.interval = const Duration(seconds: 1)});

  final Duration interval;

  static const double _originLat = 6.9271;
  static const double _originLon = 79.8612;
  static const double _radiusMeters = 1800;

  @override
  Future<LocationAvailability> availability({bool request = false}) async =>
      LocationAvailability.available;

  @override
  Stream<LocationFix> watch() {
    var angle = 0.0;
    var tick = 0;
    return Stream.periodic(interval, (_) {
      tick++;
      // 0 → 72 km/h and back over a 90-tick cycle, with a short stop.
      final phase = (tick % 90) / 90;
      final speed = phase < 0.1 ? 0.0 : 20 * math.sin(math.pi * (phase - 0.1) / 0.9);
      angle += speed * interval.inMilliseconds / 1000 / _radiusMeters;
      final north = _radiusMeters * math.cos(angle);
      final east = _radiusMeters * math.sin(angle);
      // Travelling counter-clockwise: heading is tangent to the circle.
      final heading = (90 - angle * 180 / math.pi) % 360;
      return LocationFix(
        latitude: _originLat + north / 111320,
        longitude: _originLon + east / (111320 * math.cos(_originLat * math.pi / 180)),
        timestamp: DateTime.now(),
        speedMps: speed,
        headingDegrees: speed > 0.5 ? heading : null,
        accuracyMeters: 6,
      );
    });
  }

  @override
  Future<bool> openSettings(LocationAvailability availability) async => false;
}

class DemoWeatherRepository implements WeatherRepository {
  @override
  Future<Result<WeatherReport>> current({
    required double latitude,
    required double longitude,
  }) async => Success(
    WeatherReport(
      temperatureC: 27,
      condition: WeatherCondition.partlyCloudy,
      isDay: DateTime.now().hour >= 6 && DateTime.now().hour < 18,
      fetchedAt: DateTime.now(),
      apparentTemperatureC: 30,
      highC: 31,
      lowC: 24,
      humidityPercent: 74,
      windSpeedKmh: 11,
    ),
  );
}

class DemoPowerRepository implements PowerRepository {
  @override
  Stream<DeviceBattery?> deviceBattery() =>
      Stream.value(const DeviceBattery(levelPercent: 76, charging: true));

  /// No simulated vehicle voltage: it would read as a real OBD-II value.
  @override
  Stream<double?> vehicleVoltage() => Stream.value(null);
}
