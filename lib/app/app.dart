import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../core/driving/driving_state_cubit.dart';
import '../features/settings/domain/services/vehicle_accent.dart';
import '../features/settings/presentation/bloc/day_night_cubit.dart';
import '../features/settings/presentation/bloc/theme_cubit.dart';
import '../features/vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../shared/models/theme_options.dart';
import 'lifecycle/app_lifecycle_observer.dart';
import 'theme/app_theme.dart';
import 'theme/app_tokens.dart';

/// Root widget. Dependencies are passed in (not looked up) so tests can
/// pump the app with fakes.
class VeltrixApp extends StatefulWidget {
  const VeltrixApp({
    required this.router,
    required this.themeCubit,
    required this.dayNightCubit,
    required this.myVehicleCubit,
    required this.drivingStateCubit,
    this.lifecycleObserver,
    super.key,
  });

  final GoRouter router;
  final ThemeCubit themeCubit;

  /// Whether the day theme shows. Started by the caller.
  final DayNightCubit dayNightCubit;

  /// The saved vehicle, app-wide so a Garage save updates the accent and
  /// Home everywhere. Started by the caller.
  final MyVehicleCubit myVehicleCubit;

  /// Whether the car is moving, app-wide so any screen can lock itself.
  /// Started by the caller.
  final DrivingStateCubit drivingStateCubit;
  final AppLifecycleObserver? lifecycleObserver;

  @override
  State<VeltrixApp> createState() => _VeltrixAppState();
}

class _VeltrixAppState extends State<VeltrixApp> {
  @override
  void initState() {
    super.initState();
    widget.lifecycleObserver?.start();
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: widget.themeCubit),
      BlocProvider.value(value: widget.dayNightCubit),
      BlocProvider.value(value: widget.myVehicleCubit),
      BlocProvider.value(value: widget.drivingStateCubit),
    ],
    child: Builder(
      builder: (context) {
        final prefs = context.watch<ThemeCubit>().state;
        final isDay = context.select((DayNightCubit c) => c.state.isDay);
        final paint = context.select((MyVehicleCubit c) => c.state.vehicle?.bodyArgb);
        return MaterialApp.router(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(
            mode: isDay ? AppThemeMode.light : prefs.mode,
            accent: prefs.accent,
            // Match my car: a paint too neutral to be an accent uses Ion.
            accentArgb: prefs.matchVehicle && paint != null
                ? vehicleAccentArgb(paint) ?? AccentColorOption.cyan.argb
                : null,
          ),
          themeAnimationDuration: AppDurations.medium,
          routerConfig: widget.router,
        );
      },
    ),
  );
}
