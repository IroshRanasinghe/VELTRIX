import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/injection.dart';
import '../core/driving/driving_state_cubit.dart';
import '../core/utils/app_logger.dart';
import '../features/connectivity/presentation/bloc/device_status_cubit.dart';
import '../features/media/domain/services/listening_history_recorder.dart';
import '../features/places/presentation/bloc/places_cubit.dart';
import '../features/settings/presentation/bloc/day_night_cubit.dart';
import '../features/settings/presentation/bloc/general_settings_cubit.dart';
import '../features/settings/presentation/bloc/theme_cubit.dart';
import '../features/settings/presentation/bloc/ui_preferences_cubit.dart';
import '../features/vehicle/presentation/bloc/my_vehicle_cubit.dart';
import 'app.dart';
import 'app_bloc_observer.dart';
import 'config/app_config.dart';
import 'demo/demo_data.dart';
import 'fatal_error_app.dart';
import 'lifecycle/app_lifecycle_observer.dart';
import 'router/app_router.dart';

/// Application initialization, in order:
/// 1. Flutter binding  2. config + logging  3. global error handlers
/// 4. dependency injection  5. run the app (theme + router are wired in
///    [VeltrixApp]; persisted preferences load on the startup route).
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  final logger = AppLogger();
  _installErrorHandlers(logger);
  Bloc.observer = AppBlocObserver(logger);

  try {
    await configureDependencies(config: config, logger: logger);
  } on Object catch (error, stackTrace) {
    logger.error('Dependency initialization failed', error, stackTrace);
    runApp(FatalErrorApp(error: error));
    return;
  }

  _registerFontLicense();

  if (config.useDemoData) {
    registerDemoRepositories(getIt);
    logger.warning('DEMO DATA: GPS, weather, media and battery are simulated');
  } else {
    // "Recently played" records real listening app-wide, whichever screen
    // is open. Not in demo mode: simulated tracks must not be persisted.
    getIt<ListeningHistoryRecorder>().start();
  }

  logger.info(
    'VELTRIX starting · ${config.environment.name}'
    '${config.hasApiBaseUrl ? '' : ' · no API configured (offline mode)'}',
  );

  // App-wide: the theme follows day/night and the saved vehicle's paint.
  final dayNightCubit = getIt<DayNightCubit>();
  final myVehicleCubit = getIt<MyVehicleCubit>();
  unawaited(dayNightCubit.start());
  unawaited(myVehicleCubit.start());
  final drivingStateCubit = getIt<DrivingStateCubit>();
  unawaited(drivingStateCubit.start());
  final placesCubit = getIt<PlacesCubit>();
  unawaited(placesCubit.start());
  final deviceStatusCubit = getIt<DeviceStatusCubit>();
  unawaited(deviceStatusCubit.start());

  runApp(
    DemoDataScope(
      enabled: config.useDemoData,
      child: VeltrixApp(
        router: getIt<AppRouter>().config,
        themeCubit: getIt<ThemeCubit>(),
        uiPreferencesCubit: getIt<UiPreferencesCubit>(),
        generalSettingsCubit: getIt<GeneralSettingsCubit>(),
        dayNightCubit: dayNightCubit,
        myVehicleCubit: myVehicleCubit,
        drivingStateCubit: drivingStateCubit,
        placesCubit: placesCubit,
        deviceStatusCubit: deviceStatusCubit,
        lifecycleObserver: getIt<AppLifecycleObserver>(),
      ),
    ),
  );
}

/// Shows the bundled display font's licence in the app's licence page.
void _registerFontLicense() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    'Barlow Condensed',
  ], await rootBundle.loadString('assets/fonts/OFL.txt'));
});

void _installErrorHandlers(AppLogger logger) {
  // Errors thrown during build, layout and paint.
  FlutterError.onError = (details) {
    logger.error(details.exceptionAsString(), details.exception, details.stack);
    if (kDebugMode) FlutterError.presentError(details);
  };

  // Uncaught asynchronous errors (futures, isolates, platform channels).
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logger.error('Uncaught error', error, stackTrace);
    return true;
  };

  // In release, show a quiet placeholder instead of the red error screen.
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const ColoredBox(
      color: Color(0xFF05070A),
      child: Center(child: Icon(Icons.warning_amber_rounded, color: Color(0xFFFFB300))),
    );
  }
}
