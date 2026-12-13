import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_info.dart';
import '../../../../shared/components/launcher_status_bar.dart';
import '../../../../shared/models/theme_options.dart';
import '../../../media/presentation/bloc/media_library_cubit.dart';
import '../../../media/presentation/bloc/media_player_cubit.dart';
import '../../../media/presentation/bloc/volume_cubit.dart';
import '../../../vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/power_cubit.dart';
import '../bloc/telemetry_cubit.dart';
import '../bloc/weather_cubit.dart';
import '../layout/home_layout.dart';
import '../widgets/atlas/atlas_content.dart';
import '../widgets/atlas/map_card.dart';
import '../widgets/atlas/status_bar_speed.dart';
import '../widgets/cards/home_weather_card.dart';
import '../widgets/cockpit/cockpit_content.dart';
import '../widgets/dashboard_actions.dart';
import '../widgets/hero/destination_bar.dart';
import '../widgets/hero/hero_panel.dart';
import '../widgets/home_top_strip.dart';
import '../widgets/launcher_navigation.dart';
import '../widgets/media_panel.dart';
import '../widgets/tile_area.dart';

/// The launcher's home screen: the Smart Dashboard.
///
/// Composition (see [HomeLayout]): a fixed hero (vehicle, GPS speed,
/// heading, trip and destinations), an always-visible media panel, and
/// weather and map cards (wide) or user tiles (other layouts), arranged
/// differently for wide and short head units, phones, tablets and desktops.
///
/// Where the layout has the rail, the user's [HomeStyle] (Settings ›
/// Appearance) picks what fills the content area: Hero, Atlas (map first,
/// mockup 03) or Cockpit (gauge first, mockup 04). The status bar and rail
/// stay the same. Portrait layouts always show Hero.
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
      BlocProvider(create: (_) => getIt<VolumeCubit>()..start()),
      // The player "Nothing playing" offers to open.
      BlocProvider(create: (_) => getIt<MediaLibraryCubit>()..start()),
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
  GoRouter? _router;
  var _wasCurrent = true;

  @override
  void initState() {
    super.initState();
    // The vehicle cubit is app-wide: retry a failed catalogue load and pick
    // up a new year on every visit.
    unawaited(context.read<MyVehicleCubit>().refresh());
    // The user may have granted location or notification access in system
    // settings meanwhile.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        context.read<TelemetryCubit>().refresh();
        context.read<MediaPlayerCubit>().refresh();
        unawaited(context.read<MediaLibraryCubit>().refreshApps());
        unawaited(context.read<MyVehicleCubit>().refresh());
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (router != _router) {
      _router?.routerDelegate.removeListener(_routeChanged);
      _router = router?..routerDelegate.addListener(_routeChanged);
    }
  }

  /// Home stays mounted under the screens it opens. Coming back to it, adopt
  /// what they saved meanwhile (Settings › Appearance's Home style, the
  /// clock, the units), however the driver got there and back.
  void _routeChanged() {
    // The navigator updates its routes in the frame after the change.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = ModalRoute.isCurrentOf(context) ?? true;
      if (current && !_wasCurrent) unawaited(context.read<DashboardCubit>().reloadPreferences());
      _wasCurrent = current;
    });
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_routeChanged);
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
        child: ResponsiveBuilder(
          builder: (context, screen) {
            final layout = HomeLayout.of(screen);
            return Scaffold(
              bottomNavigationBar: layout.usesRail ? null : const _BottomBar(),
              body: SafeArea(
                child: layout.usesRail
                    ? _LandscapeShell(layout: layout, screen: screen)
                    : ResponsiveBuilder(
                        builder: (context, safe) => switch (layout) {
                          HomeLayout.tabletPortrait => _TabletPortraitLayout(screen: safe),
                          _ => _PhoneLayout(screen: safe),
                        },
                      ),
              ),
            );
          },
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

void _open(BuildContext context, String route) => context.push(route);

HeroActions _heroActions(BuildContext context) {
  final state = context.watch<DashboardCubit>().state;
  final cubit = context.read<DashboardCubit>();
  return HeroActions(
    units: state.units,
    use24Hour: state.use24HourClock,
    onToggleClock: () =>
        saveDashboardChange(context, () => cubit.setUse24HourClock(value: !state.use24HourClock)),
    onOpenGarage: () => _open(context, FeatureDestination.vehicle.path),
    onOpenDrivingMode: () => _open(context, FeatureDestination.drivingMode.path),
    onOpenNavigation: () => _open(context, FeatureDestination.navigation.path),
    onOpenStatus: () => _open(context, FeatureDestination.connectivity.path),
    onOpenVoice: () => _open(context, FeatureDestination.voiceAssistant.path),
  );
}

void _openEntry(BuildContext context, RailEntry entry) {
  if (entry != RailEntry.home) _open(context, entry.route);
}

/// Landscape layouts. Wide (mockups 02–05): the status bar across the
/// top, then the rail beside the content. Short (mockup 25): no status
/// bar; the rail runs the full height with the mark at its top, beside a
/// one-line greeting and clock over the content. Either way the user's
/// [HomeStyle] picks the content.
class _LandscapeShell extends StatelessWidget {
  const _LandscapeShell({required this.layout, required this.screen});

  final HomeLayout layout;

  /// The whole screen, which decides whether the rail has labels.
  final ScreenInfo screen;

  @override
  Widget build(BuildContext context) {
    final style = context.select((DashboardCubit c) => c.state.homeStyle);
    final short = layout == HomeLayout.compactLandscape;
    final rail = LauncherRail(
      labelled: HomeMetrics.railLabelled(layout, screen),
      showMark: short,
      onOpen: (entry) => _openEntry(context, entry),
    );
    Widget content(ScreenInfo area) => switch (style) {
      HomeStyle.hero when short => _CompactLandscapeLayout(screen: area),
      HomeStyle.hero => _WideLayout(screen: area),
      _ => _StyledLayout(style: style, compact: short, screen: area),
    };
    if (short) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rail,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: HomeMetrics.compactGap + 4),
                  // Atlas has no room for a speed card on short screens:
                  // the speed sits in the strip, beside the clock.
                  child: _HomeTopStrip(showSpeed: style == HomeStyle.atlas),
                ),
                Expanded(child: ResponsiveBuilder(builder: (context, area) => content(area))),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _HomeStatusBar(),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              rail,
              Expanded(child: ResponsiveBuilder(builder: (context, area) => content(area))),
            ],
          ),
        ),
      ],
    );
  }
}

/// The greeting and clock with Home's clock setting (tap toggles
/// 12/24-hour), on short landscape screens and phones; with [showSpeed],
/// the GPS speed too (Atlas on short screens).
class _HomeTopStrip extends StatelessWidget {
  const _HomeTopStrip({this.phone = false, this.showSpeed = false});

  final bool phone;
  final bool showSpeed;

  @override
  Widget build(BuildContext context) {
    final use24Hour = context.select((DashboardCubit c) => c.state.use24HourClock);
    final units = context.select((DashboardCubit c) => c.state.units);
    return HomeTopStrip(
      phone: phone,
      use24Hour: use24Hour,
      onToggleClock: () => saveDashboardChange(
        context,
        () => context.read<DashboardCubit>().setUse24HourClock(value: !use24Hour),
      ),
      speed: showSpeed
          ? StatusBarSpeed(
              units: units,
              onTap: () => _open(context, FeatureDestination.drivingMode.path),
            )
          : null,
    );
  }
}

/// The status bar with Home's clock setting (tap toggles 12/24-hour) and
/// media volume. Its own widget, so only it rebuilds when they change.
class _HomeStatusBar extends StatelessWidget {
  const _HomeStatusBar();

  @override
  Widget build(BuildContext context) {
    final use24Hour = context.select((DashboardCubit c) => c.state.use24HourClock);
    final audio = context.select((VolumeCubit c) => c.state.status);
    return LauncherStatusBar(
      use24HourClock: use24Hour,
      onToggleClock: () => saveDashboardChange(
        context,
        () => context.read<DashboardCubit>().setUse24HourClock(value: !use24Hour),
      ),
      volumePercent: audio?.percent,
      volumeSilent: audio?.isSilent ?? false,
    );
  }
}

/// Atlas (mockup 03) or Cockpit (mockup 04) beside the rail, with the same
/// page padding as Hero; capped on desktop monitors like Hero.
class _StyledLayout extends StatelessWidget {
  const _StyledLayout({required this.style, required this.compact, required this.screen});

  final HomeStyle style;
  final bool compact;
  final ScreenInfo screen;

  @override
  Widget build(BuildContext context) {
    final units = context.select((DashboardCubit c) => c.state.units);
    void openMedia() => _open(context, FeatureDestination.media.path);
    void openGarage() => _open(context, FeatureDestination.vehicle.path);
    final content = style == HomeStyle.cockpit
        ? CockpitContent(
            units: units,
            compact: compact,
            onOpenMedia: openMedia,
            onOpenGarage: openGarage,
          )
        : AtlasContent(
            units: units,
            compact: compact,
            onOpenMedia: openMedia,
            onOpenGarage: openGarage,
            onOpenNavigation: () => _open(context, FeatureDestination.navigation.path),
            onOpenVoice: () => _open(context, FeatureDestination.voiceAssistant.path),
          );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _maxWidth(screen)),
        child: Padding(
          // On short screens the top strip above is already spaced.
          padding: compact
              ? const EdgeInsets.fromLTRB(
                  HomeMetrics.compactGap,
                  0,
                  HomeMetrics.compactGap,
                  HomeMetrics.compactGap,
                )
              : EdgeInsets.all(HomeMetrics.gap(screen)),
          child: content,
        ),
      ),
    );
  }
}

/// Desktop monitors cap the composition instead of stretching it. Wide
/// head units (≥ 2:1) always use the full width.
double _maxWidth(ScreenInfo screen) => screen.isUltraWide ? double.infinity : 1880.0;

/// Wide head units, landscape tablets, POS, laptops and desktops, under
/// the status bar and beside the rail (mockups 02 and 05): the chamfered
/// hero │ media, weather and map cards.
class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.screen});

  final ScreenInfo screen;

  @override
  Widget build(BuildContext context) {
    final gap = HomeMetrics.gap(screen);
    final side = HomeMetrics.sideColumnWidth(screen.width);
    final heroWidth = screen.width - side - gap * 3;
    final speedFont = switch (heroWidth) {
      < 620 => 96.0,
      < 1000 => 120.0,
      _ => 156.0,
    };
    final units = context.select((DashboardCubit c) => c.state.units);
    final mediaEmpty = context.select(
      (MediaPlayerCubit c) => HomeMediaPanel.isEmpty(c.state.current),
    );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _maxWidth(screen)),
        child: Padding(
          padding: EdgeInsets.all(gap),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: HeroPanel(
                  actions: _heroActions(context),
                  showcase: true,
                  speedFontSize: speedFont,
                  padding: screen.height < 640
                      ? const EdgeInsets.all(AppSpacing.lg)
                      : const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                          vertical: AppSpacing.lg + AppSpacing.xs,
                        ),
                ),
              ),
              SizedBox(width: gap),
              SizedBox(
                width: side,
                child: LayoutBuilder(
                  builder: (context, column) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: HomeMetrics.mediaHeight(column.maxHeight, empty: mediaEmpty),
                        child: HomeMediaPanel(
                          onOpenMedia: () => _open(context, FeatureDestination.media.path),
                        ),
                      ),
                      SizedBox(height: gap),
                      HomeWeatherCard(units: units),
                      SizedBox(height: gap),
                      const Expanded(
                        // The real map; a tap hands the position to the maps
                        // app (mockup 02's "Your area · tap for Maps").
                        child: MapCard(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Short landscape (1280×480, 800×480 units; phones on their side), under
/// the top strip and beside the icon rail (mockup 25): hero + narrow media,
/// the chip strip below.
class _CompactLandscapeLayout extends StatelessWidget {
  const _CompactLandscapeLayout({required this.screen});

  final ScreenInfo screen;

  @override
  Widget build(BuildContext context) {
    const gap = HomeMetrics.compactGap;
    return Padding(
      // The top strip above is one touch target tall and already spaced.
      padding: const EdgeInsets.fromLTRB(gap, 0, gap, gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: HeroPanel(
                    actions: _heroActions(context),
                    showHeader: false,
                    speedFontSize: 84,
                    destinationHeight: 48,
                    padding: const EdgeInsets.all(14),
                  ),
                ),
                const SizedBox(width: gap),
                SizedBox(
                  width: HomeMetrics.compactMediaWidth(screen.width),
                  child: HomeMediaPanel(
                    onOpenMedia: () => _open(context, FeatureDestination.media.path),
                  ),
                ),
              ],
            ),
          ),
          TileChipStrip(columns: 2, onOpenRoute: (route) => _open(context, route)),
        ],
      ),
    );
  }
}

/// Portrait tablets and POS: a full-width hero over media and tiles side
/// by side, with the bottom bar.
class _TabletPortraitLayout extends StatelessWidget {
  const _TabletPortraitLayout({required this.screen});

  final ScreenInfo screen;

  @override
  Widget build(BuildContext context) {
    final gap = HomeMetrics.gap(screen);
    return Padding(
      padding: EdgeInsets.all(gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 6,
            child: HeroPanel(
              actions: _heroActions(context),
              speedFontSize: screen.width >= 900 ? 132 : 112,
            ),
          ),
          SizedBox(height: gap),
          Expanded(
            flex: 4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: HomeMediaPanel(
                    onOpenMedia: () => _open(context, FeatureDestination.media.path),
                  ),
                ),
                SizedBox(width: gap),
                Expanded(child: TileArea(onOpenRoute: (route) => _open(context, route))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Phones (mockup 26), above the bottom bar: the greeting and clock, the
/// hero card (car, speed, trip lines), a "Where to?" card filling the
/// rest of the screen, and the media card. The user's tiles (mockup notes:
/// "a grid on phones") follow below the fold. On screens too short for
/// the first part (small phones, large text) "Where to?" keeps its touch
/// height and the page scrolls.
class _PhoneLayout extends StatelessWidget {
  const _PhoneLayout({required this.screen});

  final ScreenInfo screen;

  /// Mockup 26: the media card's height (×1.3 on a 390 dp phone).
  static const double _mediaHeight = 196;

  @override
  Widget build(BuildContext context) {
    final gap = HomeMetrics.gap(screen);
    final actions = _heroActions(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(gap + 4, gap / 2, gap + 4, 0),
          sliver: const SliverToBoxAdapter(child: _HomeTopStrip(phone: true)),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: gap),
          sliver: SliverToBoxAdapter(
            child: HeroPanel(
              actions: actions,
              phone: true,
              speedFontSize: 70,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.all(gap),
          sliver: SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: WhereToCard(onOpenNavigation: actions.onOpenNavigation)),
                SizedBox(height: gap),
                // A fixed height also answers the sliver's intrinsic-height
                // query without asking the panel.
                SizedBox(
                  height: _mediaHeight,
                  child: HomeMediaPanel(
                    onOpenMedia: () => _open(context, FeatureDestination.media.path),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(gap, 0, gap, gap),
          sliver: SliverToBoxAdapter(
            child: TileArea(shrinkWrap: true, onOpenRoute: (route) => _open(context, route)),
          ),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar();

  @override
  Widget build(BuildContext context) =>
      LauncherBottomBar(onOpen: (entry) => _openEntry(context, entry));
}
