import 'dart:async';

import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/domain/entities/now_playing.dart';
import 'package:veltrix/features/dashboard/domain/entities/power_status.dart';
import 'package:veltrix/features/dashboard/domain/entities/weather_report.dart';
import 'package:veltrix/features/dashboard/domain/repositories/location_repository.dart';
import 'package:veltrix/features/dashboard/domain/repositories/media_session_repository.dart';
import 'package:veltrix/features/dashboard/domain/repositories/power_repository.dart';
import 'package:veltrix/features/dashboard/domain/repositories/weather_repository.dart';

/// Scriptable location provider: set [current], push fixes with [emit].
class FakeLocationRepository implements LocationRepository {
  FakeLocationRepository({this.current = LocationAvailability.available, this.afterRequest});

  LocationAvailability current;

  /// Availability after a permission request; defaults to [current].
  LocationAvailability? afterRequest;
  int requestCount = 0;
  final List<LocationAvailability> openedSettingsFor = [];
  final StreamController<LocationFix> _fixes = StreamController.broadcast();

  void emit(LocationFix fix) => _fixes.add(fix);
  void fail(Object error) => _fixes.addError(error);

  @override
  Future<LocationAvailability> availability({bool request = false}) async {
    if (request && current == LocationAvailability.denied) {
      requestCount++;
      current = afterRequest ?? current;
    }
    return current;
  }

  @override
  Stream<LocationFix> watch() => _fixes.stream;

  @override
  Future<bool> openSettings(LocationAvailability availability) async {
    openedSettingsFor.add(availability);
    return true;
  }

  Future<void> dispose() => _fixes.close();
}

class FakeWeatherRepository implements WeatherRepository {
  FakeWeatherRepository({this.result});

  /// `null` never completes, like a slow network.
  Result<WeatherReport>? result;
  final List<(double, double)> requests = [];

  @override
  Future<Result<WeatherReport>> current({
    required double latitude,
    required double longitude,
  }) async {
    requests.add((latitude, longitude));
    return result ?? const Failed(NetworkFailure(NetworkFailureReason.noConnection));
  }
}

class FakePowerRepository implements PowerRepository {
  FakePowerRepository({this.device, this.voltage});

  final DeviceBattery? device;
  final double? voltage;

  @override
  Stream<DeviceBattery?> deviceBattery() => Stream.value(device);

  @override
  Stream<double?> vehicleVoltage() => Stream.value(voltage);
}

class FakeMediaSessionRepository implements MediaSessionRepository {
  FakeMediaSessionRepository(this.nowPlaying);

  final NowPlaying? nowPlaying;
  int toggles = 0;

  @override
  Stream<NowPlaying?> watch() => Stream.value(nowPlaying);

  @override
  Future<void> togglePlayPause() async => toggles++;

  @override
  Future<void> skipNext() async {}

  @override
  Future<void> skipPrevious() async {}
}

const sampleTrack = NowPlaying(
  title: 'Midnight Drive (Extended Mix)',
  artist: 'Neon Avenue',
  source: 'Spotify',
  isPlaying: true,
  position: Duration(minutes: 1, seconds: 20),
  duration: Duration(minutes: 4),
);

LocationFix fixAt(
  DateTime time, {
  double latitude = 6.9271,
  double longitude = 79.8612,
  double? speedMps,
  double? heading,
  double accuracy = 5,
}) => LocationFix(
  latitude: latitude,
  longitude: longitude,
  timestamp: time,
  speedMps: speedMps,
  headingDegrees: heading,
  accuracyMeters: accuracy,
);

final sampleWeather = WeatherReport(
  temperatureC: 29.4,
  condition: WeatherCondition.partlyCloudy,
  isDay: true,
  fetchedAt: DateTime(2026, 12, 12, 10),
  apparentTemperatureC: 33,
  highC: 31,
  lowC: 24,
  humidityPercent: 78,
  windSpeedKmh: 12,
);
