import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/app.dart';
import 'package:veltrix/app/router/app_router.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/driving/driving_state_cubit.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/connectivity/presentation/bloc/device_status_cubit.dart';
import 'package:veltrix/features/connectivity/presentation/bloc/gps_status_cubit.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/power_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/weather_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/media_library_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/media_player_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/volume_cubit.dart';
import 'package:veltrix/features/navigation/domain/maps_app.dart';
import 'package:veltrix/features/navigation/domain/maps_launcher.dart';
import 'package:veltrix/features/places/presentation/bloc/places_cubit.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/about_cubit.dart';
import 'package:veltrix/features/settings/presentation/bloc/day_night_cubit.dart';
import 'package:veltrix/features/settings/presentation/bloc/general_settings_cubit.dart';
import 'package:veltrix/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:veltrix/features/settings/presentation/bloc/ui_preferences_cubit.dart';
import 'package:veltrix/features/startup/presentation/bloc/startup_cubit.dart';
import 'package:veltrix/features/vehicle/presentation/bloc/garage_cubit.dart';
import 'package:veltrix/features/vehicle/presentation/bloc/my_vehicle_cubit.dart';

import 'connectivity_fakes.dart';
import 'dashboard_fakes.dart';
import 'map_fakes.dart';
import 'media_fakes.dart';
import 'mocks.dart';
import 'navigation_fakes.dart';
import 'places_fakes.dart';
import 'vehicle_fakes.dart';

/// Wires the real app with a mocked [SettingsRepository] and fake device
/// data sources, and registers the route-level factories page builders
/// resolve from [getIt].
class TestApp {
  TestApp({
    this.stored = const AppSettings(),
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
    FakePlacesRepository? places,
    FakeNetworkRepository? network,
    FakeBluetoothRepository? bluetooth,
    FakeGnssRepository? gnss,

    /// Which maps apps are installed. Both, by default.
    Set<MapsApp> installedMapsApps = const {MapsApp.googleMaps, MapsApp.waze},

    /// The day/night clock. The default is late evening in UTC: night by
    /// the clock fallback and at the default test fix (Colombo), so page
    /// tests render the night style whatever the machine's time zone.
    DateTime Function()? now,

    /// The host platform. Android by default (the main target).
    PlatformCapabilities platform = const PlatformCapabilities(platform: TargetPlatform.android),

    /// Map tiles for every `MapCard`. Tiles that never arrive, by default:
    /// no test touches the network.
    TileProvider? tiles,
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
       vehiclePhotoRepository = vehiclePhotos ?? FakeVehiclePhotoRepository(),
       placesRepository = places ?? FakePlacesRepository(),
       networkRepository = network ?? FakeNetworkRepository(),
       bluetoothRepository = bluetooth ?? FakeBluetoothRepository(),
       gnssRepository = gnss ?? FakeGnssRepository(isSupported: platform.canReadGnssStatus),
       lifecycle = FakeAppLifecycleObserver() {
    registerTestFallbacks();
    // Like the real repository: a saved dashboard group is what the next load returns.
    var current = stored;
    when(repository.load).thenAnswer((_) async => Success(current));
    when(() => repository.saveTheme(any())).thenAnswer((_) async => const Success(null));
    when(() => repository.saveDashboard(any())).thenAnswer((invocation) async {
      current = current.copyWith(
        dashboard: invocation.positionalArguments.first as DashboardPreferences,
      );
      return const Success(null);
    });
    when(() => repository.saveFavoriteApps(any())).thenAnswer((_) async => const Success(null));
    when(() => repository.saveUi(any())).thenAnswer((_) async => const Success(null));
    when(() => repository.saveGeneral(any())).thenAnswer((_) async => const Success(null));
    when(repository.reset).thenAnswer((_) async => const Success(null));
    themeCubit = ThemeCubit(repository);
    uiPreferencesCubit = UiPreferencesCubit(repository, platform);
    generalSettingsCubit = GeneralSettingsCubit(repository);
    dayNightCubit = DayNightCubit(
      themeCubit,
      locationRepository,
      platform,
      now: now ?? () => DateTime.utc(2026, 12, 12, 20),
    );
    drivingStateCubit = DrivingStateCubit(locationRepository);
    placesCubit = PlacesCubit(placesRepository);
    myVehicleCubit = MyVehicleCubit(vehicleCatalogueRepository, vehicleProfileRepository);
    deviceStatusCubit = DeviceStatusCubit(
      locationRepository,
      powerRepository,
      networkRepository,
      bluetoothRepository,
      gnssRepository,
      platform,
      lifecycle,
      MockAppLogger(),
    );
    getIt
      ..registerSingleton<MapsLauncher>(FakeMapsLauncher(installedMapsApps))
      ..registerSingleton<TileProvider>(tiles ?? PendingTileProvider())
      ..registerFactory<StartupCubit>(
        () => StartupCubit(repository, minimumDuration: Duration.zero),
      )
      ..registerFactory<DashboardCubit>(() => DashboardCubit(repository))
      ..registerFactory<TelemetryCubit>(() => TelemetryCubit(locationRepository, MockAppLogger()))
      ..registerFactory<WeatherCubit>(() => WeatherCubit(weatherRepository))
      ..registerFactory<PowerCubit>(() => PowerCubit(powerRepository))
      ..registerFactory<GpsStatusCubit>(
        () => GpsStatusCubit(gnssRepository, locationRepository, MockAppLogger()),
      )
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
      ..registerFactory<AboutCubit>(
        () => AboutCubit(repository, vehicleProfileRepository, vehiclePhotoRepository, platform),
      )
      ..registerFactory<GarageCubit>(
        () => GarageCubit(
          vehicleCatalogueRepository,
          vehicleProfileRepository,
          vehiclePhotoRepository,
        ),
      );
  }

  /// What the mocked repository loads.
  final AppSettings stored;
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
  final FakePlacesRepository placesRepository;
  final FakeNetworkRepository networkRepository;
  final FakeBluetoothRepository bluetoothRepository;
  final FakeGnssRepository gnssRepository;

  /// What `DeviceStatusCubit` hears about resumes.
  final FakeAppLifecycleObserver lifecycle;
  late final ThemeCubit themeCubit;
  late final UiPreferencesCubit uiPreferencesCubit;
  late final GeneralSettingsCubit generalSettingsCubit;
  late final DayNightCubit dayNightCubit;

  /// App-wide, as in bootstrap: Home reads this instance.
  late final MyVehicleCubit myVehicleCubit;

  /// App-wide; fed by [locationRepository] speeds.
  late final DrivingStateCubit drivingStateCubit;

  /// App-wide; fed by [placesRepository].
  late final PlacesCubit placesCubit;

  /// App-wide, as in bootstrap: the Status screen reads this instance.
  late final DeviceStatusCubit deviceStatusCubit;

  Future<GoRouter> pump(WidgetTester tester, {String? initialLocation}) async {
    final router = initialLocation == null
        ? createAppRouter()
        : createAppRouter(initialLocation: initialLocation);
    addTearDown(router.dispose);
    addTearDown(themeCubit.close);
    // Startup applies the stored theme; a test that starts past it gets the
    // same, so a stored style (e.g. Always day) really renders.
    if (initialLocation != null && initialLocation != AppRoutes.startup) {
      themeCubit.apply(stored.theme);
      uiPreferencesCubit.apply(stored.ui);
      generalSettingsCubit.apply(stored.general);
    }
    unawaited(dayNightCubit.start());
    unawaited(myVehicleCubit.start());
    unawaited(drivingStateCubit.start());
    unawaited(placesCubit.start());
    unawaited(deviceStatusCubit.start());
    await tester.pumpWidget(
      _ClosesOnDispose(
        // Keyed per TestApp: re-pumping another TestApp in the same test
        // disposes (and closes) this one instead of updating it in place.
        key: ObjectKey(this),
        cubits: [
          dayNightCubit,
          myVehicleCubit,
          drivingStateCubit,
          placesCubit,
          deviceStatusCubit,
          uiPreferencesCubit,
          generalSettingsCubit,
        ],
        child: VeltrixApp(
          router: router,
          themeCubit: themeCubit,
          uiPreferencesCubit: uiPreferencesCubit,
          generalSettingsCubit: generalSettingsCubit,
          dayNightCubit: dayNightCubit,
          myVehicleCubit: myVehicleCubit,
          drivingStateCubit: drivingStateCubit,
          placesCubit: placesCubit,
          deviceStatusCubit: deviceStatusCubit,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }
}

/// Feeds a 15 m/s (54 km/h) fix so the app-wide [DrivingStateCubit] reports
/// moving.
Future<void> startMoving(WidgetTester tester, TestApp app) async {
  app.locationRepository.emit(
    LocationFix(
      latitude: 6.9,
      longitude: 79.8,
      // Now: the driving state ages a speed by its fix's own time.
      timestamp: DateTime.now(),
      speedMps: 15,
    ),
  );
  await tester.pump();
  await tester.pump();
  expect(app.drivingStateCubit.state.moving, isTrue);
}

/// Closes the app-wide cubits when the test's widget tree is torn down, so
/// their timers are gone before flutter_test checks for pending timers
/// (which runs before `addTearDown` callbacks).
class _ClosesOnDispose extends StatefulWidget {
  const _ClosesOnDispose({required this.cubits, required this.child, super.key});

  final List<BlocBase<Object?>> cubits;
  final Widget child;

  @override
  State<_ClosesOnDispose> createState() => _ClosesOnDisposeState();
}

class _ClosesOnDisposeState extends State<_ClosesOnDispose> {
  @override
  void dispose() {
    for (final cubit in widget.cubits) {
      unawaited(cubit.close());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
