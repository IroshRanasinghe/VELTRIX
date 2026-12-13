import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../core/driving/driving_state_cubit.dart';
import '../features/connectivity/presentation/bloc/device_status_cubit.dart';
import '../features/places/presentation/bloc/places_cubit.dart';
import '../features/settings/domain/entities/app_settings.dart';
import '../features/settings/domain/services/vehicle_accent.dart';
import '../features/settings/presentation/bloc/day_night_cubit.dart';
import '../features/settings/presentation/bloc/general_settings_cubit.dart';
import '../features/settings/presentation/bloc/theme_cubit.dart';
import '../features/settings/presentation/bloc/ui_preferences_cubit.dart';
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
    required this.uiPreferencesCubit,
    required this.generalSettingsCubit,
    required this.dayNightCubit,
    required this.myVehicleCubit,
    required this.drivingStateCubit,
    required this.placesCubit,
    required this.deviceStatusCubit,
    this.lifecycleObserver,
    super.key,
  });

  final GoRouter router;
  final ThemeCubit themeCubit;

  /// Motion (applied to `MediaQuery.disableAnimations`), density (the
  /// theme's `visualDensity`) and full screen (the system bars).
  final UiPreferencesCubit uiPreferencesCubit;

  /// Units and the speedometer source.
  final GeneralSettingsCubit generalSettingsCubit;

  /// Whether the day theme shows. Started by the caller.
  final DayNightCubit dayNightCubit;

  /// The saved vehicle, app-wide so a Garage save updates the accent and
  /// Home everywhere. Started by the caller.
  final MyVehicleCubit myVehicleCubit;

  /// Whether the car is moving, app-wide so any screen can lock itself.
  /// Started by the caller.
  final DrivingStateCubit drivingStateCubit;

  /// Home and Work addresses, app-wide. Started by the caller.
  final PlacesCubit placesCubit;

  /// Every device source (GPS, Bluetooth, network, power…), app-wide for
  /// the Status screen and the status bar. Started by the caller.
  final DeviceStatusCubit deviceStatusCubit;
  final AppLifecycleObserver? lifecycleObserver;

  @override
  State<VeltrixApp> createState() => _VeltrixAppState();
}

class _VeltrixAppState extends State<VeltrixApp> {
  /// Whether the system bars follow the stored Full screen value yet. Not
  /// before startup has loaded it, so a user who turned it off never sees
  /// the default's immersive flash.
  bool _barsApplied = false;

  @override
  void initState() {
    super.initState();
    widget.lifecycleObserver?.start();
    final ui = widget.uiPreferencesCubit;
    if (ui.loaded) _applySystemBars(ui.state.fullScreen);
  }

  /// Full screen hides the status and navigation bars where there are any
  /// (Android, iOS); desktop windows are left alone.
  void _applySystemBars(bool fullScreen) {
    _barsApplied = true;
    if (!widget.uiPreferencesCubit.canHideSystemBars) return;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        fullScreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: widget.themeCubit),
      BlocProvider.value(value: widget.uiPreferencesCubit),
      BlocProvider.value(value: widget.generalSettingsCubit),
      BlocProvider.value(value: widget.dayNightCubit),
      BlocProvider.value(value: widget.myVehicleCubit),
      BlocProvider.value(value: widget.drivingStateCubit),
      BlocProvider.value(value: widget.placesCubit),
      BlocProvider.value(value: widget.deviceStatusCubit),
    ],
    child: BlocListener<UiPreferencesCubit, UiPreferences>(
      listenWhen: (previous, current) => !_barsApplied || previous.fullScreen != current.fullScreen,
      listener: (_, prefs) => _applySystemBars(prefs.fullScreen),
      child: Builder(
        builder: (context) {
          final prefs = context.watch<ThemeCubit>().state;
          final isDay = context.select((DayNightCubit c) => c.state.isDay);
          final paint = context.select((MyVehicleCubit c) => c.state.vehicle?.bodyArgb);
          final reducesMotion = context.select((UiPreferencesCubit c) => c.state.reducesMotion);
          final density = context.select((UiPreferencesCubit c) => c.state.density);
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
              density: density,
            ),
            themeAnimationDuration: AppDurations.medium,
            routerConfig: widget.router,
            // Reduced and Off motion both turn animation down app-wide; the
            // OS setting still applies on its own.
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(disableAnimations: media.disableAnimations || reducesMotion),
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    ),
  );
}
