import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_error_mapper.dart';
import '../../domain/entities/weather_report.dart';

/// Current weather from Open-Meteo (https://open-meteo.com): free, no API
/// key, no account. Uses its own [Dio] so the app's auth token is never sent
/// to a third party.
@lazySingleton
class WeatherRemoteDataSource {
  const WeatherRemoteDataSource(@Named(weatherDioName) this._dio);

  static const weatherDioName = 'weatherDio';
  static const baseUrl = 'https://api.open-meteo.com/v1';

  final Dio _dio;

  /// Coordinates are rounded to 2 decimals (about 1 km) before they leave
  /// the device: enough for weather, less precise than the real position.
  static double roundCoordinate(double value) => (value * 100).roundToDouble() / 100;

  Future<WeatherReport> fetchCurrent({
    required double latitude,
    required double longitude,
    DateTime? now,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(
        '/forecast',
        queryParameters: {
          'latitude': roundCoordinate(latitude),
          'longitude': roundCoordinate(longitude),
          'current':
              'temperature_2m,apparent_temperature,relative_humidity_2m,'
              'weather_code,wind_speed_10m,is_day',
          'daily': 'temperature_2m_max,temperature_2m_min',
          'forecast_days': 1,
          'timezone': 'auto',
        },
      );
    } on DioException catch (e) {
      throw AppException(mapDioException(e), cause: e);
    }
    try {
      return parse(response.data, fetchedAt: now ?? DateTime.now());
    } on Object catch (e) {
      throw AppException(UnexpectedFailure('Unexpected weather response: $e'), cause: e);
    }
  }

  /// Parses an Open-Meteo `/forecast` response. Throws on a missing
  /// required field.
  static WeatherReport parse(Object? json, {required DateTime fetchedAt}) {
    final root = json! as Map<String, Object?>;
    final current = root['current']! as Map<String, Object?>;
    final daily = root['daily'] as Map<String, Object?>?;

    double? firstOf(String key) {
      final values = daily?[key];
      return values is List && values.isNotEmpty ? (values.first as num?)?.toDouble() : null;
    }

    return WeatherReport(
      temperatureC: (current['temperature_2m']! as num).toDouble(),
      condition: WeatherCondition.fromWmoCode((current['weather_code']! as num).toInt()),
      isDay: (current['is_day'] as num?) != 0,
      fetchedAt: fetchedAt,
      apparentTemperatureC: (current['apparent_temperature'] as num?)?.toDouble(),
      humidityPercent: (current['relative_humidity_2m'] as num?)?.round(),
      windSpeedKmh: (current['wind_speed_10m'] as num?)?.toDouble(),
      highC: firstOf('temperature_2m_max'),
      lowC: firstOf('temperature_2m_min'),
    );
  }
}
