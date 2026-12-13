import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:veltrix/app/config/app_config.dart';
import 'package:veltrix/app/lifecycle/app_lifecycle_observer.dart';
import 'package:veltrix/app/router/app_router.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/network/api_client.dart';
import 'package:veltrix/core/network/auth_token_provider.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/core/storage/key_value_store.dart';
import 'package:veltrix/core/storage/secure_store.dart';
import 'package:veltrix/core/utils/app_logger.dart';
import 'package:veltrix/features/connectivity/domain/repositories/bluetooth_repository.dart';
import 'package:veltrix/features/connectivity/domain/repositories/gnss_repository.dart';
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart';
import 'package:veltrix/features/connectivity/presentation/bloc/device_status_cubit.dart';
import 'package:veltrix/features/connectivity/presentation/bloc/gps_status_cubit.dart';
import 'package:veltrix/features/media/data/repositories/platform_media_session_repository.dart';
import 'package:veltrix/features/media/domain/repositories/audio_repository.dart';
import 'package:veltrix/features/media/domain/repositories/media_apps_repository.dart';
import 'package:veltrix/features/media/domain/repositories/media_session_repository.dart';
import 'package:veltrix/features/media/domain/repositories/recent_tracks_repository.dart';
import 'package:veltrix/features/media/domain/services/listening_history_recorder.dart';
import 'package:veltrix/features/media/presentation/bloc/media_library_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/media_player_cubit.dart';
import 'package:veltrix/features/media/presentation/bloc/volume_cubit.dart';
import 'package:veltrix/features/settings/domain/repositories/settings_repository.dart';
import 'package:veltrix/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:veltrix/features/startup/presentation/bloc/startup_cubit.dart';

import '../../helpers/mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GetIt container;

  setUp(() async {
    await inMemoryPreferences(); // swap the platform before DI resolves prefs
    container = GetIt.asNewInstance();
    await configureDependencies(config: testConfig, logger: AppLogger(), container: container);
  });

  tearDown(() => container.reset());

  test('registers config and logger supplied by bootstrap', () {
    expect(container<AppConfig>(), same(testConfig));
    expect(container.isRegistered<AppLogger>(), isTrue);
  });

  test('resolves every core and feature dependency', () {
    expect(container<Dio>(), isA<Dio>());
    expect(container<ApiClient>(), isA<ApiClient>());
    expect(container<AuthTokenProvider>(), isA<AuthTokenProvider>());
    expect(container<KeyValueStore>(), isA<KeyValueStore>());
    expect(container<SecureStore>(), isA<SecureStore>());
    expect(container<PlatformCapabilities>(), isA<PlatformCapabilities>());
    expect(container<SettingsRepository>(), isA<SettingsRepository>());
    expect(container<ThemeCubit>(), isA<ThemeCubit>());
    expect(container<StartupCubit>(), isA<StartupCubit>());
    expect(container<AppRouter>(), isA<AppRouter>());
    expect(container<AppLifecycleObserver>(), isA<AppLifecycleObserver>());
    expect(container<MediaSessionRepository>(), isA<PlatformMediaSessionRepository>());
    expect(container<AudioRepository>(), isA<AudioRepository>());
    expect(container<MediaAppsRepository>(), isA<MediaAppsRepository>());
    expect(container<RecentTracksRepository>(), isA<RecentTracksRepository>());
    expect(container<ListeningHistoryRecorder>(), isA<ListeningHistoryRecorder>());
    expect(container<MediaPlayerCubit>(), isA<MediaPlayerCubit>());
    expect(container<VolumeCubit>(), isA<VolumeCubit>());
    expect(container<MediaLibraryCubit>(), isA<MediaLibraryCubit>());
    expect(container<NetworkRepository>(), isA<NetworkRepository>());
    expect(container<BluetoothRepository>(), isA<BluetoothRepository>());
    expect(container<GnssRepository>(), isA<GnssRepository>());
    expect(container<DeviceStatusCubit>(), same(container<DeviceStatusCubit>()));
    expect(container<GpsStatusCubit>(), isNot(same(container<GpsStatusCubit>())));
  });

  test('Dio is configured from AppConfig', () {
    final dio = container<Dio>();
    expect(dio.options.baseUrl, testConfig.apiBaseUrl);
    expect(dio.options.connectTimeout, testConfig.connectTimeout);
  });

  test('singletons are shared, cubits for routes are fresh', () {
    expect(container<Dio>(), same(container<Dio>()));
    expect(container<ThemeCubit>(), same(container<ThemeCubit>()));
    expect(container<StartupCubit>(), isNot(same(container<StartupCubit>())));
  });
}
