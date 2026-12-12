import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:veltrix/app/config/app_config.dart';
import 'package:veltrix/core/network/auth_token_provider.dart';
import 'package:veltrix/core/storage/key_value_store.dart';
import 'package:veltrix/core/storage/secure_store.dart';
import 'package:veltrix/core/utils/app_logger.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/domain/repositories/settings_repository.dart';

class MockKeyValueStore extends Mock implements KeyValueStore {}

class MockSecureStore extends Mock implements SecureStore {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

class MockSettingsRepository extends Mock implements SettingsRepository {}

class MockAuthTokenProvider extends Mock implements AuthTokenProvider {}

class MockAppLogger extends Mock implements AppLogger {}

/// Registers fallback values for `any()` matchers on custom types.
void registerTestFallbacks() {
  registerFallbackValue(const ThemePreferences());
  registerFallbackValue(const DashboardPreferences());
  registerFallbackValue(const UiPreferences());
  registerFallbackValue(const FavoriteAppsPreferences());
  registerFallbackValue(const GeneralSettings());
}

/// Swaps the SharedPreferences platform for an in-memory fake and returns a
/// ready cache-backed instance.
Future<SharedPreferencesWithCache> inMemoryPreferences([Map<String, Object> data = const {}]) {
  SharedPreferencesAsyncPlatform.instance = data.isEmpty
      ? InMemorySharedPreferencesAsync.empty()
      : InMemorySharedPreferencesAsync.withData(data);
  return SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions());
}

const testConfig = AppConfig(
  environment: AppEnvironment.development,
  apiBaseUrl: 'https://api.example.test',
  enableNetworkLogging: false,
);
