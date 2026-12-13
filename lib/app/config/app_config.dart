import 'package:flutter/foundation.dart';

/// Deployment environment, selected at build time with `--dart-define=APP_ENV=…`.
enum AppEnvironment {
  development,
  staging,
  production;

  static AppEnvironment parse(String value) => AppEnvironment.values.firstWhere(
    (env) => env.name == value.trim().toLowerCase(),
    orElse: () => AppEnvironment.development,
  );
}

/// Immutable application configuration.
///
/// Values come from compile-time defines so no URL, credential or secret is
/// hardcoded in source. Supply them with `--dart-define` or
/// `--dart-define-from-file=config/env.json` (see `config/env.example.json`).
@immutable
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    this.connectTimeout = const Duration(seconds: 15),
    this.sendTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 30),
    this.enableNetworkLogging = kDebugMode,
    this.mapTileUrl = defaultMapTileUrl,
    bool demoData = false,
  }) : _demoData = demoData;

  factory AppConfig.fromEnvironment() => AppConfig(
    environment: AppEnvironment.parse(
      const String.fromEnvironment('APP_ENV', defaultValue: 'development'),
    ),
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    mapTileUrl: const String.fromEnvironment('MAP_TILE_URL', defaultValue: defaultMapTileUrl),
    demoData: const bool.fromEnvironment('VELTRIX_DEMO_DATA'),
  );

  /// OpenStreetMap's public tile server: for development only. Its usage
  /// policy does not allow a distributed app to depend on it, so a release
  /// build must set `MAP_TILE_URL` to a provider whose terms allow that.
  static const defaultMapTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  final AppEnvironment environment;

  /// Empty when no backend is configured; the app must keep working offline.
  final String apiBaseUrl;
  final Duration connectTimeout;
  final Duration sendTimeout;
  final Duration receiveTimeout;

  /// Request/response logging. Defaults to debug builds only.
  final bool enableNetworkLogging;

  /// Raster tile URL template (`{z}`, `{x}`, `{y}`) for the Home map card,
  /// from `--dart-define=MAP_TILE_URL=…`.
  final String mapTileUrl;

  final bool _demoData;

  /// Replace device data sources (GPS, weather, media, battery) with
  /// simulated ones, for development on emulators and desktops. Enabled
  /// with `--dart-define=VELTRIX_DEMO_DATA=true`; never in production.
  /// Every panel fed by demo data shows a DEMO DATA badge.
  bool get useDemoData => _demoData && !isProduction;

  bool get hasApiBaseUrl => apiBaseUrl.trim().isNotEmpty;
  bool get isProduction => environment == AppEnvironment.production;
}
