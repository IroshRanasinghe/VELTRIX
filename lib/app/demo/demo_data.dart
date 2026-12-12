import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import '../../features/dashboard/data/demo/demo_dashboard_repositories.dart';
import '../../features/dashboard/domain/repositories/location_repository.dart';
import '../../features/dashboard/domain/repositories/power_repository.dart';
import '../../features/dashboard/domain/repositories/weather_repository.dart';
import '../../features/media/data/demo/demo_media_session_repository.dart';
import '../../features/media/domain/repositories/media_session_repository.dart';

/// Swaps the device data sources for simulated ones. Call after
/// `configureDependencies` and before anything resolves them; only when
/// `AppConfig.useDemoData` is on.
void registerDemoRepositories(GetIt locator) {
  locator
    ..unregister<LocationRepository>()
    ..registerLazySingleton<LocationRepository>(DemoLocationRepository.new)
    ..unregister<WeatherRepository>()
    ..registerLazySingleton<WeatherRepository>(DemoWeatherRepository.new)
    ..unregister<PowerRepository>()
    ..registerLazySingleton<PowerRepository>(DemoPowerRepository.new)
    ..unregister<MediaSessionRepository>()
    ..registerLazySingleton<MediaSessionRepository>(DemoMediaSessionRepository.new);
}

/// Tells the widgets below whether the device data they show is simulated,
/// so they can carry a DEMO DATA badge.
class DemoDataScope extends InheritedWidget {
  const DemoDataScope({required this.enabled, required super.child, super.key});

  final bool enabled;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DemoDataScope>()?.enabled ?? false;

  @override
  bool updateShouldNotify(DemoDataScope oldWidget) => enabled != oldWidget.enabled;
}
