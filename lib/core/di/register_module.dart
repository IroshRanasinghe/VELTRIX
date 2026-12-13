import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/config/app_config.dart';
import '../../features/dashboard/data/datasources/weather_remote_data_source.dart';
import '../network/dio_factory.dart';
import '../network/interceptors/auth_interceptor.dart';
import '../platform/platform_capabilities.dart';

/// Registrations for third-party types that cannot be annotated directly.
@module
abstract class RegisterModule {
  /// Resolved before `runApp` so preference reads are synchronous afterwards.
  @singleton
  @preResolve
  Future<SharedPreferencesWithCache> get sharedPreferences =>
      SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions());

  @lazySingleton
  ImagePicker get imagePicker => ImagePicker();

  /// Bundled assets (the vehicle catalogue). Swappable in tests.
  @lazySingleton
  AssetBundle get assetBundle => rootBundle;

  /// Network link changes for the Status screen.
  @lazySingleton
  Connectivity get connectivity => Connectivity();

  @lazySingleton
  FlutterSecureStorage get flutterSecureStorage => const FlutterSecureStorage();

  @lazySingleton
  PlatformCapabilities get platformCapabilities => PlatformCapabilities.current();

  @lazySingleton
  Dio dio(AppConfig config, AuthInterceptor authInterceptor) =>
      createDio(config: config, authInterceptor: authInterceptor);

  /// Open-Meteo client for the dashboard weather widget.
  @lazySingleton
  @Named(WeatherRemoteDataSource.weatherDioName)
  Dio weatherDio(AppConfig config) =>
      createPublicApiDio(config: config, baseUrl: WeatherRemoteDataSource.baseUrl);
}
