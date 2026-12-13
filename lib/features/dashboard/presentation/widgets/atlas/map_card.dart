import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../app/config/app_config.dart';
import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../navigation/domain/maps_launcher.dart';
import '../../../domain/entities/location_fix.dart';
import '../../bloc/telemetry_cubit.dart';
import '../home_common.dart';
import '../location_status.dart';
import 'atlas_handoff.dart';

/// A real OpenStreetMap view of where the car is (mockup 03, "Atlas").
///
/// Never fake (phase 2 constraints): the map shows only with a real fix, and
/// only while tiles load. With no fix it says "No location yet" and how to
/// fix that; when tiles cannot be fetched (3 failures in a row since the
/// last tile loaded, or every tile asked for failed before any loaded) it
/// says "Map needs internet" and a tap retries. "© OpenStreetMap
/// contributors" is on the map whenever the map shows.
///
/// The map takes no pan or zoom. Tapping it hands the current position to
/// the default maps app (the card owns that hand-off and shows the
/// "Couldn't open a maps app" snackbar), then calls [onOpenMaps] so Home can
/// react to a successful hand-off; it is not called when the hand-off fails
/// or there is nothing to show. The camera follows the fix, recentring at
/// most once per [followInterval]; the dot is always drawn at the fix itself.
///
/// Reads [TelemetryCubit] and `GeneralSettingsCubit` from the tree.
class MapCard extends StatefulWidget {
  const MapCard({
    this.onOpenMaps,
    this.tileProvider,
    this.tileUrl,
    this.launcher,
    this.bottomInset = 0,
    this.followInterval = const Duration(seconds: 5),
    this.now = DateTime.now,
    super.key,
  });

  /// Called after the maps app (or its web fallback) opened; optional
  /// (Hero has nothing to do after the hand-off).
  final VoidCallback? onOpenMaps;

  /// Where tiles come from. `null` uses a `TileProvider` registered in
  /// `getIt` if there is one (page tests and the render harness register a
  /// fake, as the router builds Home), otherwise the network with VELTRIX's
  /// `User-Agent`. Tests pass a fake so nothing touches the network.
  final TileProvider? tileProvider;

  /// Tile URL template; defaults to [AppConfig.mapTileUrl].
  final String? tileUrl;

  /// Maps hand-off, injectable for tests; defaults to the DI-registered one.
  final MapsLauncher? launcher;

  /// Space kept clear at the bottom for what Home floats over the map (the
  /// vehicle strip), so the chip and attribution stay visible.
  final double bottomInset;

  final Duration followInterval;

  /// The clock, injectable for tests.
  final DateTime Function() now;

  /// Camera zoom: street level.
  static const double zoom = 15;

  /// Tile failures in a row (since the last tile that loaded) after which the
  /// map is replaced by the "needs internet" placeholder.
  static const int failureLimit = 3;

  @override
  State<MapCard> createState() => _MapCardState();

  /// Tile styling, first pass (mockups 02 and 03 draw the map as plain
  /// street lines on the card's surface). A light OSM tile's land is red
  /// 242, its streets white and its main roads warm (red 247–255), while
  /// water, parks, buildings and labels are darker in red. So the red
  /// channel alone gives a grey "street" mask: black at red 242 and below,
  /// white at 255. Opaque, so no tile underneath shows through.
  static const List<double> streetMask = [
    _gain, 0, 0, 0, -_gain * _landRed, //
    _gain, 0, 0, 0, -_gain * _landRed, //
    _gain, 0, 0, 0, -_gain * _landRed, //
    0, 0, 0, 1, 0, //
  ];

  /// Tile styling, second pass: paints [streetMask] from [ground] (black)
  /// to [road] (white), channel by channel.
  static List<double> streetColours({required Color ground, required Color road}) {
    final g = [ground.r, ground.g, ground.b];
    final r = [road.r, road.g, road.b];
    return [
      for (var row = 0; row < 3; row++) ...[
        for (var col = 0; col < 3; col++) col == row ? r[row] - g[row] : 0,
        0,
        g[row] * 255,
      ],
      0, 0, 0, 1, 0, //
    ];
  }

  /// OSM's land red: the mask is black up to here and white at 255.
  static const double _landRed = 242;
  static const double _gain = 255 / (255 - _landRed);
}

class _MapCardState extends State<MapCard> {
  final _controller = MapController();
  late final TileProvider _provider;

  /// The card made [_provider] itself, so it disposes it.
  var _ownsProvider = false;
  var _mapReady = false;

  /// Failures since the last tile that loaded.
  var _failures = 0;

  /// Some tile has loaded in this attempt (lifts the "Loading map…" cover).
  var _loaded = false;
  final _loadedTiles = <TileCoordinates>{};
  var _attempt = 0;
  final _requested = <TileCoordinates>{};
  final _failed = <TileCoordinates>{};
  Timer? _trailing;
  late DateTime _lastRecentre;

  @override
  void initState() {
    super.initState();
    final given =
        widget.tileProvider ?? (getIt.isRegistered<TileProvider>() ? getIt<TileProvider>() : null);
    _ownsProvider = given == null;
    // A mutable map: flutter_map's TileLayer writes its own User-Agent into
    // it with putIfAbsent, which throws on a const map.
    _provider = given ?? NetworkTileProvider(headers: {'User-Agent': AppConstants.userAgent});
    _lastRecentre = widget.now();
  }

  @override
  void dispose() {
    _trailing?.cancel();
    _controller.dispose();
    // An injected or registered provider belongs to its owner.
    if (_ownsProvider) _provider.dispose();
    super.dispose();
  }

  /// Tiles cannot load: 3 failures since the last tile loaded (so driving
  /// out of coverage after the map worked still says so), or, before any
  /// tile loaded, every tile the card asked for has failed (a small card
  /// shows only one or two).
  bool get _needsInternet =>
      _failures >= MapCard.failureLimit ||
      (!_loaded && _requested.isNotEmpty && _failed.containsAll(_requested));

  String get _tileUrl =>
      widget.tileUrl ??
      (getIt.isRegistered<AppConfig>()
          ? getIt<AppConfig>().mapTileUrl
          : AppConfig.defaultMapTileUrl);

  void _tileFailed(TileCoordinates coordinates) {
    if (!mounted) return;
    setState(() {
      _failures++;
      _failed.add(coordinates);
    });
  }

  /// Called on every build of a loaded tile: only a tile's first load
  /// counts as a success.
  void _tileLoaded(TileCoordinates coordinates) {
    if (_loadedTiles.contains(coordinates)) return;
    // Called while tiles build: update after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_loadedTiles.add(coordinates)) return;
      setState(() {
        _loaded = true;
        _failures = 0;
      });
    });
  }

  void _retry() => setState(() {
    _failures = 0;
    _loaded = false;
    _mapReady = false;
    _requested.clear();
    _failed.clear();
    _loadedTiles.clear();
    _trailing?.cancel();
    _attempt++;
  });

  void _follow() {
    if (!_mapReady) return;
    final elapsed = widget.now().difference(_lastRecentre);
    if (elapsed >= widget.followInterval) {
      _trailing?.cancel();
      _trailing = null;
      return _recentre();
    }
    if (_trailing != null) return;
    // Too soon: recentre once the interval is up, on whatever fix is latest
    // by then, so the camera always ends on the newest position.
    _trailing = Timer(widget.followInterval - elapsed, () {
      _trailing = null;
      if (mounted) _recentre();
    });
  }

  void _recentre() {
    final fix = context.read<TelemetryCubit>().state.fix;
    if (fix == null || !_mapReady) return;
    _lastRecentre = widget.now();
    _controller.move(LatLng(fix.latitude, fix.longitude), MapCard.zoom);
  }

  Future<void> _openMaps() async {
    // The live fix at tap time, not the one this build saw.
    final fix = context.read<TelemetryCubit>().state.fix;
    if (fix == null) return;
    final opened = await handOffToMaps(
      context,
      (l, app) => l.showLocation(fix.latitude, fix.longitude, preferred: app),
      launcher: widget.launcher,
    );
    if (opened && mounted) widget.onOpenMaps?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final light = Theme.of(context).brightness == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        border: Border.all(color: colors.outlineVariant),
        color: colors.surfaceContainer,
        boxShadow: light
            ? [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: 0.07),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: BlocSelector<TelemetryCubit, TelemetryState, bool>(
          selector: (state) => state.fix != null,
          builder: (context, hasFix) {
            if (!hasFix) return _NoLocation(bottomInset: widget.bottomInset);
            if (_needsInternet) {
              return _Placeholder(
                icon: Icons.cloud_off_rounded,
                title: 'Map needs internet',
                detail: 'Tap to retry',
                semanticLabel: 'Map needs internet. Retry',
                onTap: _retry,
              );
            }
            return _map(context, light: light);
          },
        ),
      ),
    );
  }

  Widget _map(BuildContext context, {required bool light}) {
    // Mockup 03's map sits a shade off the white card by day; mockup 02's
    // is the card's own midnight.
    final ground = light ? context.colors.surfaceContainerLow : context.colors.surfaceContainer;
    final fix = context.read<TelemetryCubit>().state.fix!;
    final center = LatLng(fix.latitude, fix.longitude);
    final tiles = TileLayer(
      urlTemplate: _tileUrl,
      userAgentPackageName: AppConstants.appName.toLowerCase(),
      tileProvider: _provider,
      maxNativeZoom: 19,
      errorTileCallback: (tile, _, _) => _tileFailed(tile.coordinates),
      tileBuilder: (context, tileWidget, tile) {
        _requested.add(tile.coordinates);
        if (tile.loadFinishedAt != null && !tile.loadError) _tileLoaded(tile.coordinates);
        return tileWidget;
      },
    );
    return BlocListener<TelemetryCubit, TelemetryState>(
      listenWhen: (a, b) => a.fix != b.fix && b.fix != null,
      listener: (context, state) => _follow(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FlutterMap(
            key: ValueKey(_attempt),
            mapController: _controller,
            options: MapOptions(
              initialCenter: center,
              initialZoom: MapCard.zoom,
              // Tapping opens the maps app, so the map itself never moves.
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
              // A retry re-keys the map but keeps the controller, and with
              // it the old camera: centre on the live fix whenever it is up.
              onMapReady: () {
                _mapReady = true;
                _recentre();
              },
              // While tiles load: the plain ground, not flutter_map's grey
              // with its placeholder grid (it reads as a fake street map).
              backgroundColor: ground,
              backgroundGridOptions: null,
            ),
            children: [
              // Street lines on the card's surface (mockups 02 and 03); the
              // dot, chip and attribution stay unfiltered.
              ColorFiltered(
                colorFilter: ColorFilter.matrix(
                  MapCard.streetColours(ground: ground, road: context.semanticColors.mapRoad),
                ),
                child: ColorFiltered(colorFilter: _streetMask, child: tiles),
              ),
              BlocSelector<TelemetryCubit, TelemetryState, LocationFix?>(
                selector: (state) => state.fix,
                builder: (context, latest) => MarkerLayer(
                  markers: [
                    if (latest != null)
                      Marker(
                        point: LatLng(latest.latitude, latest.longitude),
                        width: _dotBox,
                        height: _dotBox,
                        child: const _YouAreHere(),
                      ),
                  ],
                ),
              ),
            ],
          ),
          // The first tiles are on their way: a muted surface, never grey
          // empty tiles.
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _loaded ? 0 : 1,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : AppDurations.medium,
              child: ColoredBox(
                color: context.colors.surfaceContainer,
                child: Center(
                  child: Text(
                    'Loading map…',
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Semantics(
              button: true,
              label: 'Map of your area. Open in maps',
              excludeSemantics: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: _openMaps),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.md + AppSpacing.xxs,
            bottom: AppSpacing.md + AppSpacing.xxs + widget.bottomInset,
            child: const IgnorePointer(child: _AreaChip()),
          ),
          Positioned(
            right: AppSpacing.sm,
            bottom: AppSpacing.sm + widget.bottomInset,
            child: const IgnorePointer(child: _Attribution()),
          ),
          const Positioned(
            top: AppSpacing.md,
            left: AppSpacing.md,
            child: IgnorePointer(child: DemoBadge()),
          ),
        ],
      ),
    );
  }

  static const ColorFilter _streetMask = ColorFilter.matrix(MapCard.streetMask);

  /// The mockup's panel radius (20), between `AppRadius.lg` and `xl`.
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(20));

  static const double _dotBox = 22;
}

/// The "you are here" dot: Ion with a soft two-step halo (mockup 03).
class _YouAreHere extends StatelessWidget {
  const _YouAreHere();

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Semantics(
      label: 'Your position',
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primary,
          boxShadow: [
            BoxShadow(color: primary.withValues(alpha: 0.2), spreadRadius: 6),
            BoxShadow(color: primary.withValues(alpha: 0.08), spreadRadius: 14),
          ],
        ),
      ),
    );
  }
}

class _AreaChip extends StatelessWidget {
  const _AreaChip();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm - 1),
        child: Text(
          'Your area · tap for Maps',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textStyles.bodySmall?.copyWith(fontSize: 13, color: colors.onSurface),
        ),
      ),
    );
  }
}

/// The OpenStreetMap licence requires this credit on the map.
class _Attribution extends StatelessWidget {
  const _Attribution();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.8),
        borderRadius: AppRadius.smAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm - 2,
          vertical: AppSpacing.xxs,
        ),
        child: Text(
          '© OpenStreetMap contributors',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textStyles.labelSmall?.copyWith(
            fontSize: 10,
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// No fix: says why and, where a tap can fix it, asks for it.
class _NoLocation extends StatelessWidget {
  const _NoLocation({required this.bottomInset});

  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TelemetryCubit>().state;
    final actionable = switch (state.availability) {
      LocationAvailability.denied ||
      LocationAvailability.serviceDisabled ||
      LocationAvailability.deniedForever => true,
      _ => false,
    };
    return _Placeholder(
      icon: Icons.location_off_rounded,
      title: 'No location yet',
      detail: locationProblem(state),
      semanticLabel: 'No location yet. ${locationProblem(state) ?? ''}',
      onTap: actionable ? () => context.read<TelemetryCubit>().resolve() : null,
      bottomInset: bottomInset,
    );
  }
}

/// Muted stand-in for the map: an icon, what is wrong and the fix, if any.
class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.icon,
    required this.title,
    required this.semanticLabel,
    this.detail,
    this.onTap,
    this.bottomInset = 0,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final String semanticLabel;
  final VoidCallback? onTap;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceContainer,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg + bottomInset,
            ),
            // Short cards drop the icon, then scale the text down, rather
            // than overflow.
            child: LayoutBuilder(
              builder: (context, constraints) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (constraints.maxHeight >= 200) ...[
                          Icon(icon, size: 40, color: colors.onSurfaceVariant),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        Text(
                          title,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.titleMedium?.copyWith(color: colors.onSurface),
                        ),
                        if (detail != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            detail!,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: context.textStyles.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
