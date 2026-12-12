import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/app.dart';
import 'package:veltrix/app/router/app_router.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/power_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/weather_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/media_library_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/media_player_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/volume_cubit.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:veltrix/features/startup/presentation/bloc/startup_cubit.dart';
import 'package:veltrix/features/vehicle/presentation/bloc/garage_cubit.dart';
import 'package:veltrix/features/vehicle/presentation/bloc/my_vehicle_cubit.dart';

import 'dashboard_fakes.dart';
import 'media_fakes.dart';
import 'mocks.dart';
import 'vehicle_fakes.dart';

/// Wires the real app with a mocked [SettingsRepository] and fake device
/// data sources, and registers the route-level factories page builders
/// resolve from [getIt].
class TestApp {
  TestApp({
    AppSettings stored = const AppSettings(),
    LocationAvailability location = LocationAvailability.available,
    FakeWeatherRepository? weather,
    FakePowerRepository? power,
    FakeMediaSessionRepository? media,
    FakeAudioRepository? audio,
    FakeMediaAppsRepository? apps,
    FakeRecentTracksRepository? recents,
    FakeMediaPreferencesRepository? mediaPreferences,
    FakeVehicleCatalogueRepository? vehicleCatalogue,
    FakeVehicleProfileRepository? vehicleProfiles,
    FakeVehiclePhotoRepository? vehiclePhotos,
  }) : repository = MockSettingsRepository(),
       locationRepository = FakeLocationRepository(current: location),
       weatherRepository = weather ?? FakeWeatherRepository(),
       powerRepository = power ?? FakePowerRepository(),
       mediaRepository = media ?? FakeMediaSessionRepository(),
       audioRepository = audio ?? FakeAudioRepository(),
       appsRepository = apps ?? FakeMediaAppsRepository(),
       recentsRepository = recents ?? FakeRecentTracksRepository(),
       mediaPreferencesRepository = mediaPreferences ?? FakeMediaPreferencesRepository(),
       vehicleCatalogueRepository = vehicleCatalogue ?? FakeVehicleCatalogueRepository(),
       vehicleProfileRepository = vehicleProfiles ?? FakeVehicleProfileRepository(),
       vehiclePhotoRepository = vehiclePhotos ?? FakeVehiclePhotoRepository() {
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
      ..registerFactory<MediaPlayerCubit>(() => MediaPlayerCubit(mediaRepository))
      ..registerFactory<VolumeCubit>(() => VolumeCubit(audioRepository))
      ..registerFactory<MediaLibraryCubit>(
        () => MediaLibraryCubit(
          appsRepository,
          mediaRepository,
          recentsRepository,
          mediaPreferencesRepository,
        ),
      )
      ..registerFactory<MyVehicleCubit>(
        () => MyVehicleCubit(vehicleCatalogueRepository, vehicleProfileRepository),
      )
      ..registerFactory<GarageCubit>(
        () => GarageCubit(
          vehicleCatalogueRepository,
          vehicleProfileRepository,
          vehiclePhotoRepository,
        ),
      );
  }

  final MockSettingsRepository repository;
  final FakeLocationRepository locationRepository;
  final FakeWeatherRepository weatherRepository;
  final FakePowerRepository powerRepository;
  final FakeMediaSessionRepository mediaRepository;
  final FakeAudioRepository audioRepository;
  final FakeMediaAppsRepository appsRepository;
  final FakeRecentTracksRepository recentsRepository;
  final FakeMediaPreferencesRepository mediaPreferencesRepository;
  final FakeVehicleCatalogueRepository vehicleCatalogueRepository;
  final FakeVehicleProfileRepository vehicleProfileRepository;
  final FakeVehiclePhotoRepository vehiclePhotoRepository;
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
