// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:connectivity_plus/connectivity_plus.dart' as _i895;
import 'package:dio/dio.dart' as _i361;
import 'package:flutter/services.dart' as _i281;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:image_picker/image_picker.dart' as _i183;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;
import 'package:veltrix/app/config/app_config.dart' as _i991;
import 'package:veltrix/app/lifecycle/app_lifecycle_observer.dart' as _i903;
import 'package:veltrix/app/router/app_router.dart' as _i754;
import 'package:veltrix/core/di/register_module.dart' as _i463;
import 'package:veltrix/core/driving/driving_state_cubit.dart' as _i220;
import 'package:veltrix/core/network/api_client.dart' as _i525;
import 'package:veltrix/core/network/auth_token_provider.dart' as _i356;
import 'package:veltrix/core/network/interceptors/auth_interceptor.dart'
    as _i104;
import 'package:veltrix/core/platform/platform_capabilities.dart' as _i488;
import 'package:veltrix/core/storage/key_value_store.dart' as _i85;
import 'package:veltrix/core/storage/secure_store.dart' as _i824;
import 'package:veltrix/core/storage/shared_preferences_key_value_store.dart'
    as _i911;
import 'package:veltrix/core/utils/app_logger.dart' as _i762;
import 'package:veltrix/features/connectivity/data/datasources/connectivity_platform_channel.dart'
    as _i75;
import 'package:veltrix/features/connectivity/data/repositories/connectivity_plus_network_repository.dart'
    as _i879;
import 'package:veltrix/features/connectivity/data/repositories/platform_bluetooth_repository.dart'
    as _i973;
import 'package:veltrix/features/connectivity/data/repositories/platform_gnss_repository.dart'
    as _i896;
import 'package:veltrix/features/connectivity/domain/repositories/bluetooth_repository.dart'
    as _i782;
import 'package:veltrix/features/connectivity/domain/repositories/gnss_repository.dart'
    as _i320;
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart'
    as _i197;
import 'package:veltrix/features/connectivity/presentation/bloc/device_status_cubit.dart'
    as _i682;
import 'package:veltrix/features/connectivity/presentation/bloc/gps_status_cubit.dart'
    as _i991;
import 'package:veltrix/features/dashboard/data/datasources/weather_remote_data_source.dart'
    as _i390;
import 'package:veltrix/features/dashboard/data/repositories/device_power_repository.dart'
    as _i751;
import 'package:veltrix/features/dashboard/data/repositories/geolocator_location_repository.dart'
    as _i416;
import 'package:veltrix/features/dashboard/data/repositories/weather_repository_impl.dart'
    as _i464;
import 'package:veltrix/features/dashboard/domain/repositories/location_repository.dart'
    as _i660;
import 'package:veltrix/features/dashboard/domain/repositories/power_repository.dart'
    as _i862;
import 'package:veltrix/features/dashboard/domain/repositories/weather_repository.dart'
    as _i474;
import 'package:veltrix/features/dashboard/presentation/bloc/dashboard_cubit.dart'
    as _i130;
import 'package:veltrix/features/dashboard/presentation/bloc/power_cubit.dart'
    as _i141;
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart'
    as _i761;
import 'package:veltrix/features/dashboard/presentation/bloc/weather_cubit.dart'
    as _i611;
import 'package:veltrix/features/media/data/datasources/media_platform_channel.dart'
    as _i35;
import 'package:veltrix/features/media/data/repositories/local_media_preferences_repository.dart'
    as _i438;
import 'package:veltrix/features/media/data/repositories/local_recent_tracks_repository.dart'
    as _i585;
import 'package:veltrix/features/media/data/repositories/platform_audio_repository.dart'
    as _i461;
import 'package:veltrix/features/media/data/repositories/platform_media_apps_repository.dart'
    as _i656;
import 'package:veltrix/features/media/data/repositories/platform_media_session_repository.dart'
    as _i189;
import 'package:veltrix/features/media/domain/repositories/audio_repository.dart'
    as _i412;
import 'package:veltrix/features/media/domain/repositories/media_apps_repository.dart'
    as _i44;
import 'package:veltrix/features/media/domain/repositories/media_preferences_repository.dart'
    as _i158;
import 'package:veltrix/features/media/domain/repositories/media_session_repository.dart'
    as _i456;
import 'package:veltrix/features/media/domain/repositories/recent_tracks_repository.dart'
    as _i659;
import 'package:veltrix/features/media/domain/services/listening_history_recorder.dart'
    as _i696;
import 'package:veltrix/features/media/presentation/bloc/media_library_cubit.dart'
    as _i944;
import 'package:veltrix/features/media/presentation/bloc/media_player_cubit.dart'
    as _i237;
import 'package:veltrix/features/media/presentation/bloc/volume_cubit.dart'
    as _i147;
import 'package:veltrix/features/navigation/data/url_maps_launcher.dart'
    as _i163;
import 'package:veltrix/features/navigation/domain/maps_launcher.dart' as _i414;
import 'package:veltrix/features/places/data/local_places_repository.dart'
    as _i63;
import 'package:veltrix/features/places/domain/repositories/places_repository.dart'
    as _i783;
import 'package:veltrix/features/places/presentation/bloc/places_cubit.dart'
    as _i754;
import 'package:veltrix/features/settings/data/datasources/settings_local_data_source.dart'
    as _i189;
import 'package:veltrix/features/settings/data/repositories/settings_repository_impl.dart'
    as _i329;
import 'package:veltrix/features/settings/domain/repositories/settings_repository.dart'
    as _i939;
import 'package:veltrix/features/settings/presentation/bloc/about_cubit.dart'
    as _i293;
import 'package:veltrix/features/settings/presentation/bloc/day_night_cubit.dart'
    as _i358;
import 'package:veltrix/features/settings/presentation/bloc/general_settings_cubit.dart'
    as _i769;
import 'package:veltrix/features/settings/presentation/bloc/theme_cubit.dart'
    as _i66;
import 'package:veltrix/features/settings/presentation/bloc/ui_preferences_cubit.dart'
    as _i324;
import 'package:veltrix/features/startup/presentation/bloc/startup_cubit.dart'
    as _i304;
import 'package:veltrix/features/vehicle/data/repositories/asset_vehicle_catalogue_repository.dart'
    as _i545;
import 'package:veltrix/features/vehicle/data/repositories/device_vehicle_photo_repository.dart'
    as _i431;
import 'package:veltrix/features/vehicle/data/repositories/local_vehicle_profile_repository.dart'
    as _i790;
import 'package:veltrix/features/vehicle/domain/repositories/vehicle_repositories.dart'
    as _i173;
import 'package:veltrix/features/vehicle/presentation/bloc/garage_cubit.dart'
    as _i34;
import 'package:veltrix/features/vehicle/presentation/bloc/my_vehicle_cubit.dart'
    as _i897;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    await gh.singletonAsync<_i460.SharedPreferencesWithCache>(
      () => registerModule.sharedPreferences,
      preResolve: true,
    );
    gh.lazySingleton<_i183.ImagePicker>(() => registerModule.imagePicker);
    gh.lazySingleton<_i281.AssetBundle>(() => registerModule.assetBundle);
    gh.lazySingleton<_i895.Connectivity>(() => registerModule.connectivity);
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.flutterSecureStorage,
    );
    gh.lazySingleton<_i488.PlatformCapabilities>(
      () => registerModule.platformCapabilities,
    );
    gh.lazySingleton<_i75.ConnectivityPlatformChannel>(
      () => const _i75.ConnectivityPlatformChannel(),
    );
    gh.lazySingleton<_i35.MediaPlatformChannel>(
      () => const _i35.MediaPlatformChannel(),
    );
    gh.lazySingleton<_i456.MediaSessionRepository>(
      () => _i189.PlatformMediaSessionRepository(
        gh<_i35.MediaPlatformChannel>(),
        gh<_i488.PlatformCapabilities>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.factory<_i237.MediaPlayerCubit>(
      () => _i237.MediaPlayerCubit(gh<_i456.MediaSessionRepository>()),
    );
    gh.lazySingleton<_i173.VehiclePhotoRepository>(
      () => _i431.DeviceVehiclePhotoRepository(
        gh<_i488.PlatformCapabilities>(),
        gh<_i762.AppLogger>(),
        gh<_i183.ImagePicker>(),
      ),
    );
    gh.lazySingleton<_i862.PowerRepository>(
      () => _i751.DevicePowerRepository(),
    );
    gh.lazySingleton<_i824.SecureStore>(
      () => _i824.FlutterSecureStore(gh<_i558.FlutterSecureStorage>()),
    );
    gh.lazySingleton<_i197.NetworkRepository>(
      () => _i879.ConnectivityPlusNetworkRepository(
        gh<_i895.Connectivity>(),
        gh<_i75.ConnectivityPlatformChannel>(),
        gh<_i488.PlatformCapabilities>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i173.VehicleCatalogueRepository>(
      () => _i545.AssetVehicleCatalogueRepository(
        gh<_i281.AssetBundle>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i44.MediaAppsRepository>(
      () => _i656.PlatformMediaAppsRepository(
        gh<_i35.MediaPlatformChannel>(),
        gh<_i488.PlatformCapabilities>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i754.AppRouter>(
      () => _i754.AppRouter(gh<_i762.AppLogger>()),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i414.MapsLauncher>(
      () => _i163.UrlMapsLauncher.system(gh<_i488.PlatformCapabilities>()),
    );
    gh.lazySingleton<_i320.GnssRepository>(
      () => _i896.PlatformGnssRepository(
        gh<_i75.ConnectivityPlatformChannel>(),
        gh<_i488.PlatformCapabilities>(),
      ),
    );
    gh.factory<_i141.PowerCubit>(
      () => _i141.PowerCubit(gh<_i862.PowerRepository>()),
    );
    gh.lazySingleton<_i412.AudioRepository>(
      () => _i461.PlatformAudioRepository(
        gh<_i35.MediaPlatformChannel>(),
        gh<_i488.PlatformCapabilities>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i356.AuthTokenProvider>(
      () => _i356.SecureStoreAuthTokenProvider(gh<_i824.SecureStore>()),
    );
    gh.lazySingleton<_i85.KeyValueStore>(
      () => _i911.SharedPreferencesKeyValueStore(
        gh<_i460.SharedPreferencesWithCache>(),
      ),
    );
    gh.lazySingleton<_i104.AuthInterceptor>(
      () => _i104.AuthInterceptor(gh<_i356.AuthTokenProvider>()),
    );
    gh.lazySingleton<_i782.BluetoothRepository>(
      () => _i973.PlatformBluetoothRepository(
        gh<_i75.ConnectivityPlatformChannel>(),
        gh<_i488.PlatformCapabilities>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i361.Dio>(
      () => registerModule.weatherDio(gh<_i991.AppConfig>()),
      instanceName: 'weatherDio',
    );
    gh.factory<_i147.VolumeCubit>(
      () => _i147.VolumeCubit(gh<_i412.AudioRepository>()),
    );
    gh.lazySingleton<_i903.AppLifecycleObserver>(
      () => _i903.AppLifecycleObserver(gh<_i762.AppLogger>()),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i660.LocationRepository>(
      () => _i416.GeolocatorLocationRepository(
        gh<_i488.PlatformCapabilities>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i220.DrivingStateCubit>(
      () => _i220.DrivingStateCubit(gh<_i660.LocationRepository>()),
    );
    gh.lazySingleton<_i189.SettingsLocalDataSource>(
      () => _i189.SettingsLocalDataSource(
        gh<_i85.KeyValueStore>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.factory<_i991.GpsStatusCubit>(
      () => _i991.GpsStatusCubit(
        gh<_i320.GnssRepository>(),
        gh<_i660.LocationRepository>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.factory<_i761.TelemetryCubit>(
      () => _i761.TelemetryCubit(
        gh<_i660.LocationRepository>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i173.VehicleProfileRepository>(
      () => _i790.LocalVehicleProfileRepository(
        gh<_i85.KeyValueStore>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i158.MediaPreferencesRepository>(
      () => _i438.LocalMediaPreferencesRepository(
        gh<_i85.KeyValueStore>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i390.WeatherRemoteDataSource>(
      () => _i390.WeatherRemoteDataSource(
        gh<_i361.Dio>(instanceName: 'weatherDio'),
      ),
    );
    gh.lazySingleton<_i783.PlacesRepository>(
      () => _i63.LocalPlacesRepository(
        gh<_i85.KeyValueStore>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i659.RecentTracksRepository>(
      () => _i585.LocalRecentTracksRepository(
        gh<_i85.KeyValueStore>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i696.ListeningHistoryRecorder>(
      () => _i696.ListeningHistoryRecorder(
        gh<_i456.MediaSessionRepository>(),
        gh<_i659.RecentTracksRepository>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.lazySingleton<_i361.Dio>(
      () => registerModule.dio(
        gh<_i991.AppConfig>(),
        gh<_i104.AuthInterceptor>(),
      ),
    );
    gh.lazySingleton<_i474.WeatherRepository>(
      () => _i464.WeatherRepositoryImpl(gh<_i390.WeatherRemoteDataSource>()),
    );
    gh.factory<_i897.MyVehicleCubit>(
      () => _i897.MyVehicleCubit(
        gh<_i173.VehicleCatalogueRepository>(),
        gh<_i173.VehicleProfileRepository>(),
      ),
    );
    gh.lazySingleton<_i682.DeviceStatusCubit>(
      () => _i682.DeviceStatusCubit(
        gh<_i660.LocationRepository>(),
        gh<_i862.PowerRepository>(),
        gh<_i197.NetworkRepository>(),
        gh<_i782.BluetoothRepository>(),
        gh<_i320.GnssRepository>(),
        gh<_i488.PlatformCapabilities>(),
        gh<_i903.AppLifecycleObserver>(),
        gh<_i762.AppLogger>(),
      ),
    );
    gh.lazySingleton<_i939.SettingsRepository>(
      () => _i329.SettingsRepositoryImpl(gh<_i189.SettingsLocalDataSource>()),
    );
    gh.factory<_i34.GarageCubit>(
      () => _i34.GarageCubit(
        gh<_i173.VehicleCatalogueRepository>(),
        gh<_i173.VehicleProfileRepository>(),
        gh<_i173.VehiclePhotoRepository>(),
      ),
    );
    gh.lazySingleton<_i769.GeneralSettingsCubit>(
      () => _i769.GeneralSettingsCubit(gh<_i939.SettingsRepository>()),
    );
    gh.lazySingleton<_i66.ThemeCubit>(
      () => _i66.ThemeCubit(gh<_i939.SettingsRepository>()),
    );
    gh.factory<_i293.AboutCubit>(
      () => _i293.AboutCubit(
        gh<_i939.SettingsRepository>(),
        gh<_i173.VehicleProfileRepository>(),
        gh<_i173.VehiclePhotoRepository>(),
        gh<_i488.PlatformCapabilities>(),
      ),
    );
    gh.lazySingleton<_i324.UiPreferencesCubit>(
      () => _i324.UiPreferencesCubit(
        gh<_i939.SettingsRepository>(),
        gh<_i488.PlatformCapabilities>(),
      ),
    );
    gh.lazySingleton<_i525.ApiClient>(
      () => _i525.ApiClient(gh<_i361.Dio>(), gh<_i991.AppConfig>()),
    );
    gh.factory<_i754.PlacesCubit>(
      () => _i754.PlacesCubit(gh<_i783.PlacesRepository>()),
    );
    gh.factory<_i944.MediaLibraryCubit>(
      () => _i944.MediaLibraryCubit(
        gh<_i44.MediaAppsRepository>(),
        gh<_i456.MediaSessionRepository>(),
        gh<_i659.RecentTracksRepository>(),
        gh<_i158.MediaPreferencesRepository>(),
      ),
    );
    gh.factory<_i304.StartupCubit>(
      () => _i304.StartupCubit(gh<_i939.SettingsRepository>()),
    );
    gh.factory<_i130.DashboardCubit>(
      () => _i130.DashboardCubit(gh<_i939.SettingsRepository>()),
    );
    gh.factory<_i611.WeatherCubit>(
      () => _i611.WeatherCubit(gh<_i474.WeatherRepository>()),
    );
    gh.factory<_i358.DayNightCubit>(
      () => _i358.DayNightCubit(
        gh<_i66.ThemeCubit>(),
        gh<_i660.LocationRepository>(),
        gh<_i488.PlatformCapabilities>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i463.RegisterModule {}
