import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/utils/result.dart';
import '../../../../shared/components/veltrix_wordmark.dart';
import '../../../../shared/models/dashboard_layout.dart';
import '../../../media/presentation/bloc/media_player_cubit.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/power_cubit.dart';
import '../bloc/telemetry_cubit.dart';
import '../bloc/weather_cubit.dart';
import '../widgets/cards/battery_card.dart';
import '../widgets/cards/clock_card.dart';
import '../widgets/cards/compass_card.dart';
import '../widgets/cards/favorites_card.dart';
import '../widgets/cards/media_card.dart';
import '../widgets/cards/navigation_card.dart';
import '../widgets/cards/speedometer_card.dart';
import '../widgets/cards/trip_card.dart';
import '../widgets/cards/weather_card.dart';
import '../widgets/dashboard_grid_view.dart';
import '../widgets/dashboard_sheets.dart';
import '../widgets/dashboard_tile.dart';
import '../widgets/dashboard_widget_info.dart';

/// The launcher's home screen.
class HomeDashboardPage extends StatelessWidget {
  const HomeDashboardPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => getIt<DashboardCubit>()..load()),
      BlocProvider(create: (_) => getIt<TelemetryCubit>()..start()),
      BlocProvider(create: (_) => getIt<WeatherCubit>()),
      BlocProvider(create: (_) => getIt<PowerCubit>()..start()),
      BlocProvider(create: (_) => getIt<MediaPlayerCubit>()..start()),
    ],
    child: const HomeDashboardView(),
  );
}

class HomeDashboardView extends StatefulWidget {
  const HomeDashboardView({super.key});

  @override
  State<HomeDashboardView> createState() => _HomeDashboardViewState();
}

class _HomeDashboardViewState extends State<HomeDashboardView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The user may have enabled location in system settings meanwhile.
    _lifecycle = AppLifecycleListener(onResume: () => context.read<TelemetryCubit>().refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editing = context.select((DashboardCubit c) => c.state.editing);
    return PopScope(
      // Back leaves edit mode instead of the launcher.
      canPop: !editing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.read<DashboardCubit>().setEditing(editing: false);
      },
      child: BlocListener<TelemetryCubit, TelemetryState>(
        listenWhen: (previous, current) =>
            previous.fix != current.fix || previous.availability != current.availability,
        listener: _feedWeather,
        child: Scaffold(
          body: SafeArea(
            child: ResponsiveBuilder(
              builder: (context, screen) => ResponsiveContent(
                child: Column(
                  children: [
                    _TopBar(compact: screen.isShortLandscape || screen.height < 520),
                    SizedBox(height: screen.height < 520 ? AppSpacing.sm : AppSpacing.md),
                    const Expanded(child: _DashboardBody()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _feedWeather(BuildContext context, TelemetryState state) {
    final weather = context.read<WeatherCubit>();
    if (state.fix case final fix?) {
      weather.updateLocation(fix.latitude, fix.longitude);
    } else if (state.availability != null && !state.isAvailable) {
      weather.locationUnavailable();
    }
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DashboardCubit>();
    final editing = context.select((DashboardCubit c) => c.state.editing);
    final hasHidden = context.select((DashboardCubit c) => c.state.hiddenKinds.isNotEmpty);
    return SizedBox(
      height: compact ? 48 : AppSpacing.minTouchTarget,
      child: Row(
        children: [
          VeltrixWordmark(fontSize: compact ? 16 : 20),
          const Spacer(),
          AnimatedSwitcher(
            duration: AppDurations.medium,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                axis: Axis.horizontal,
                axisAlignment: 1,
                child: child,
              ),
            ),
            child: editing
                ? Row(
                    key: const ValueKey('editing'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasHidden)
                        TextButton.icon(
                          onPressed: () => _addWidget(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add'),
                        ),
                      TextButton(
                        onPressed: () => _confirmReset(context),
                        child: const Text('Reset'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton(
                        onPressed: () => cubit.setEditing(editing: false),
                        child: const Text('Done'),
                      ),
                    ],
                  )
                : Row(
                    key: const ValueKey('idle'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Customize dashboard',
                        icon: const Icon(Icons.dashboard_customize_rounded),
                        onPressed: () => cubit.setEditing(editing: true),
                      ),
                      IconButton(
                        tooltip: 'Settings',
                        icon: const Icon(Icons.settings_rounded),
                        onPressed: () => context.push(AppRoutes.settings),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final cubit = context.read<DashboardCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset dashboard?'),
        content: const Text('Widgets return to their default positions and sizes.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
        ],
      ),
    );
    if ((confirmed ?? false) && context.mounted) await _save(context, cubit.resetLayout);
  }
}

Future<void> _addWidget(BuildContext context) async {
  final cubit = context.read<DashboardCubit>();
  final kind = await showAddWidgetSheet(context, cubit.state.hiddenKinds);
  if (kind != null && context.mounted) await _save(context, () => cubit.add(kind));
}

/// Runs a dashboard change and tells the user if it could not be saved
/// (the change still applies for this session).
Future<void> _save(BuildContext context, Future<Result<void>> Function() change) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await change();
  if (result.isSuccess) return;
  messenger.showSnackBar(const SnackBar(content: Text('Could not save the dashboard layout')));
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DashboardCubit>().state;
    if (!state.loaded) return const SizedBox.shrink();
    return DashboardGridView(
      placementsFor: state.placementsFor,
      onAddWidget: () => _addWidget(context),
      tileBuilder: (context, placement, index, displayed) =>
          _tile(context, state, placement, index, displayed),
    );
  }

  Widget _tile(
    BuildContext context,
    DashboardState state,
    DashboardWidgetPlacement placement,
    int index,
    List<DashboardWidgetPlacement> displayed,
  ) {
    final cubit = context.read<DashboardCubit>();
    final kind = placement.kind!;
    return DashboardTile(
      placement: placement,
      index: index,
      editing: state.editing,
      onEnterEditMode: () => cubit.setEditing(editing: true),
      onDropped: (dragged) => _save(context, () => cubit.move(dragged, index, from: displayed)),
      onResize: () => _save(context, () => cubit.cycleSize(kind, from: displayed)),
      onRemove: () => _save(context, () => cubit.remove(kind, from: displayed)),
      onEditFavorites: kind == DashboardWidgetKind.favorites
          ? () async {
              final ids = await showFavoritesSheet(context, state.favoriteIds);
              if (ids != null && context.mounted) {
                await _save(context, () => cubit.setFavorites(ids));
              }
            }
          : null,
      child: _card(context, state, kind),
    );
  }

  Widget _card(BuildContext context, DashboardState state, DashboardWidgetKind kind) {
    void open(String route) => context.push(route);
    final cubit = context.read<DashboardCubit>();
    return switch (kind) {
      DashboardWidgetKind.clock => ClockCard(
        use24Hour: state.use24HourClock,
        showSeconds: state.showSeconds,
        onTap: () => cubit.setUse24HourClock(value: !state.use24HourClock),
      ),
      DashboardWidgetKind.weather => WeatherCard(units: state.units),
      DashboardWidgetKind.speedometer => SpeedometerCard(
        units: state.units,
        onOpen: () => open(FeatureDestination.drivingMode.path),
      ),
      DashboardWidgetKind.compass => const CompassCard(),
      DashboardWidgetKind.vehicle => TripCard(
        units: state.units,
        onOpenVehicle: () => open(FeatureDestination.vehicle.path),
      ),
      DashboardWidgetKind.favorites => FavoritesCard(
        shortcuts: DashboardShortcut.resolve(state.favoriteIds),
        onLaunch: (shortcut) => open(shortcut.route),
      ),
      DashboardWidgetKind.media => MediaCard(onOpen: () => open(FeatureDestination.media.path)),
      DashboardWidgetKind.navigation => NavigationCard(
        onOpen: () => open(FeatureDestination.navigation.path),
      ),
      DashboardWidgetKind.battery => BatteryCard(
        onOpenVehicle: () => open(FeatureDestination.vehicle.path),
      ),
    };
  }
}
