import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../features/settings/domain/entities/app_settings.dart';
import '../features/settings/presentation/bloc/theme_cubit.dart';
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
    this.lifecycleObserver,
    super.key,
  });

  final GoRouter router;
  final ThemeCubit themeCubit;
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
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.themeCubit,
    child: BlocBuilder<ThemeCubit, ThemePreferences>(
      builder: (context, prefs) => MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(
          // Interim until the day/night cubit decides: only Always day is resolved here.
          mode: prefs.dayNight == DayNightMode.alwaysDay ? AppThemeMode.light : prefs.mode,
          accent: prefs.accent,
        ),
        themeAnimationDuration: AppDurations.medium,
        routerConfig: widget.router,
      ),
    ),
  );
}
