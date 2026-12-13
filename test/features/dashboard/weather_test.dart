import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/data/datasources/weather_remote_data_source.dart';
import 'package:veltrix/features/dashboard/data/repositories/weather_repository_impl.dart';
import 'package:veltrix/features/dashboard/domain/entities/weather_report.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/weather_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/weather_presentation.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/dashboard_fakes.dart';

const openMeteoSample = {
  'current': {
    'time': '2026-12-12T10:00',
    'temperature_2m': 29.4,
    'apparent_temperature': 33.1,
    'relative_humidity_2m': 78,
    'weather_code': 2,
    'wind_speed_10m': 11.6,
    'is_day': 1,
  },
  'daily': {
    'time': ['2026-12-12'],
    'temperature_2m_max': [31.2],
    'temperature_2m_min': [24.0],
  },
};

/// Answers every request with [body] (or a connection error) and records it.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.body);

  final String? body;
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? _, Future<void>? _) async {
    last = options;
    if (body == null) {
      throw DioException.connectionError(requestOptions: options, reason: 'offline');
    }
    return ResponseBody.fromString(
      body!,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('WeatherCondition.fromWmoCode', () {
    test('maps representative codes', () {
      expect(WeatherCondition.fromWmoCode(0), WeatherCondition.clear);
      expect(WeatherCondition.fromWmoCode(2), WeatherCondition.partlyCloudy);
      expect(WeatherCondition.fromWmoCode(45), WeatherCondition.fog);
      expect(WeatherCondition.fromWmoCode(63), WeatherCondition.rain);
      expect(WeatherCondition.fromWmoCode(66), WeatherCondition.freezingRain);
      expect(WeatherCondition.fromWmoCode(75), WeatherCondition.snow);
      expect(WeatherCondition.fromWmoCode(95), WeatherCondition.thunderstorm);
      expect(WeatherCondition.fromWmoCode(1234), WeatherCondition.unknown);
    });
  });

  group('WeatherRemoteDataSource', () {
    test('parses an Open-Meteo response', () {
      final report = WeatherRemoteDataSource.parse(openMeteoSample, fetchedAt: DateTime(2026));
      expect(report.temperatureC, 29.4);
      expect(report.condition, WeatherCondition.partlyCloudy);
      expect(report.isDay, isTrue);
      expect(report.highC, 31.2);
      expect(report.lowC, 24.0);
      expect(report.humidityPercent, 78);
      expect(report.windSpeedKmh, 11.6);
    });

    test('optional fields may be missing', () {
      final report = WeatherRemoteDataSource.parse({
        'current': {'temperature_2m': 5, 'weather_code': 71},
      }, fetchedAt: DateTime(2026));
      expect(report.condition, WeatherCondition.snow);
      expect(report.highC, isNull);
    });

    test('sends coordinates rounded to about 1 km', () async {
      final adapter = _StubAdapter('{"current":{"temperature_2m":20,"weather_code":0}}');
      final dio = Dio(BaseOptions(baseUrl: WeatherRemoteDataSource.baseUrl))
        ..httpClientAdapter = adapter;
      await WeatherRemoteDataSource(dio).fetchCurrent(latitude: 6.927123, longitude: 79.861234);
      expect(adapter.last!.queryParameters['latitude'], 6.93);
      expect(adapter.last!.queryParameters['longitude'], 79.86);
      expect(adapter.last!.headers.containsKey('Authorization'), isFalse);
    });

    test('repository maps connection errors to NetworkFailure', () async {
      final dio = Dio()..httpClientAdapter = _StubAdapter(null);
      final repository = WeatherRepositoryImpl(WeatherRemoteDataSource(dio));
      final result = await repository.current(latitude: 1, longitude: 2);
      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    test('repository maps malformed responses to UnexpectedFailure', () async {
      final dio = Dio()..httpClientAdapter = _StubAdapter('{"nope":true}');
      final repository = WeatherRepositoryImpl(WeatherRemoteDataSource(dio));
      final result = await repository.current(latitude: 1, longitude: 2);
      expect(result.failureOrNull, isA<UnexpectedFailure>());
    });
  });

  group('WeatherCubit', () {
    late FakeWeatherRepository repository;
    late DateTime now;

    setUp(() {
      repository = FakeWeatherRepository(result: Success(sampleWeather));
      now = DateTime(2026, 12, 12, 10);
    });

    WeatherCubit build() => WeatherCubit(repository, now: () => now);

    test('fetches on the first fix', () async {
      final cubit = build();
      await cubit.updateLocation(6.9, 79.8);
      expect(cubit.state.status, WeatherStatus.ready);
      expect(cubit.state.report, sampleWeather);
      await cubit.close();
    });

    test('does not refetch for nearby fixes within the interval', () async {
      final cubit = build();
      await cubit.updateLocation(6.9, 79.8);
      now = now.add(const Duration(minutes: 5));
      await cubit.updateLocation(6.91, 79.8);
      expect(repository.requests, hasLength(1));
      await cubit.close();
    });

    test('refetches after moving far or after the interval', () async {
      final cubit = build();
      await cubit.updateLocation(6.9, 79.8);
      await cubit.updateLocation(7.1, 79.8); // ~22 km
      expect(repository.requests, hasLength(2));
      now = now.add(const Duration(minutes: 16));
      await cubit.updateLocation(7.1, 79.8);
      expect(repository.requests, hasLength(3));
      await cubit.close();
    });

    test('keeps the last report when a refresh fails', () async {
      final cubit = build();
      await cubit.updateLocation(6.9, 79.8);
      repository.result = const Failed(NetworkFailure(NetworkFailureReason.timeout));
      await cubit.refresh();
      expect(cubit.state.status, WeatherStatus.ready);
      expect(cubit.state.report, sampleWeather);
      expect(cubit.state.failure, isA<NetworkFailure>());
      await cubit.close();
    });

    test('reports failure when nothing was ever fetched', () async {
      repository.result = const Failed(NetworkFailure(NetworkFailureReason.noConnection));
      final cubit = build();
      await cubit.updateLocation(6.9, 79.8);
      expect(cubit.state.status, WeatherStatus.failed);
      await cubit.close();
    });

    test('locationUnavailable only shows when there is no report yet', () async {
      final cubit = build()..locationUnavailable();
      expect(cubit.state.status, WeatherStatus.locationUnavailable);
      await cubit.updateLocation(6.9, 79.8);
      cubit.locationUnavailable();
      expect(cubit.state.status, WeatherStatus.ready);
      await cubit.close();
    });
  });

  testWidgets('rain never shows a snow glyph', (tester) async {
    late (IconData, Color) rain;
    late (IconData, Color) snow;
    WeatherReport report(WeatherCondition c) =>
        WeatherReport(temperatureC: 20, condition: c, isDay: true, fetchedAt: DateTime(2026));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(mode: AppThemeMode.automotive),
        home: Builder(
          builder: (context) {
            rain = weatherIcon(report(WeatherCondition.rain), context);
            snow = weatherIcon(report(WeatherCondition.snow), context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(rain.$1, Icons.umbrella_rounded);
    expect(rain.$1, isNot(Icons.cloudy_snowing));
    expect(rain.$1, isNot(snow.$1));
  });
}
