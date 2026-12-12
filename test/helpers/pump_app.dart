import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/app.dart';
import 'package:veltrix/app/router/app_router.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/data/repositories/idle_media_session_repository.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/domain/repositories/media_session_repository.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/media_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/power_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/weather_cubit.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:veltrix/features/startup/presentation/bloc/startup_cubit.dart';

import 'dashboard_fakes.dart';
import 'mocks.dart';

/// Wires the real app with a mocked [SettingsRepository] and fake device
/// data sources, and registers the route-level factories page builders
/// resolve from [getIt].
class TestApp {
  TestApp({
    AppSettings stored = const AppSettings(),
    LocationAvailability location = LocationAvailability.available,
    FakeWeatherRepository? weather,
    FakePowerRepository? power,
    MediaSessionRepository? media,
  }) : repository = MockSettingsRepository(),
       locationRepository = FakeLocationRepository(current: location),
       weatherRepository = weather ?? FakeWeatherRepository(),
       powerRepository = power ?? FakePowerRepository(),
       mediaRepository = media ?? const IdleMediaSessionRepository() {
    registerTestFallbacks();
    when(repository.load).thenAnswer((_) async => Success(stored));
    when(() => repository.saveTheme(any())).thenAnswer((_) async => const Success(null));
    when(() => repository.saveDashboard(any())).thenAnswer((_) async => const Success(null));
    when(() => repository.saveFavoriteApps(any())).thenAnswer((_) async => const Success(null));
    themeCubit = ThemeCubit(repository);
    getIt
      ..registerFactory<StartupCubit>(
        () => StartupCubit(repository, minimumDuration: Duration.zero),
      )
      ..registerFactory<DashboardCubit>(() => DashboardCubit(repository))
      ..registerFactory<TelemetryCubit>(() => TelemetryCubit(locationRepository, MockAppLogger()))
      ..registerFactory<WeatherCubit>(() => WeatherCubit(weatherRepository))
      ..registerFactory<PowerCubit>(() => PowerCubit(powerRepository))
      ..registerFactory<MediaCubit>(() => MediaCubit(mediaRepository));
  }

  final MockSettingsRepository repository;
  final FakeLocationRepository locationRepository;
  final FakeWeatherRepository weatherRepository;
  final FakePowerRepository powerRepository;
  final MediaSessionRepository mediaRepository;
  late final ThemeCubit themeCubit;

  Future<GoRouter> pump(WidgetTester tester, {String? initialLocation}) async {
    final router = initialLocation == null
        ? createAppRouter()
        : createAppRouter(initialLocation: initialLocation);
    addTearDown(router.dispose);
    addTearDown(themeCubit.close);
    await tester.pumpWidget(VeltrixApp(router: router, themeCubit: themeCubit));
    await tester.pumpAndSettle();
    return router;
  }
}
