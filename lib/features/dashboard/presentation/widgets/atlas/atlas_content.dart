import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../app/theme/app_typography.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../shared/components/hero_surface.dart';
import '../../../../navigation/domain/maps_launcher.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../../../vehicle/domain/entities/vehicle_catalogue.dart';
import '../../../../vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../../../../vehicle/presentation/widgets/vehicle_artwork.dart';
import '../../../../vehicle/presentation/widgets/vehicle_preview.dart';
import '../../../domain/entities/location_fix.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../bloc/weather_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../../layout/home_layout.dart';
import '../hero/destination_bar.dart';
import '../home_common.dart';
import '../location_status.dart';
import '../media_panel.dart';
import '../weather_presentation.dart';
import 'atlas_handoff.dart';
import 'map_card.dart';
import 'quick_places.dart';

/// The Atlas Home content (mockup 03): map first, with quick places.
///
/// Fills the area right of the rail and under the status bar; the caller
/// adds the page padding. Wide: a side card ("Where to?", quick places, GPS
/// speed and trip) │ the map with the car card floating at its foot │ media
/// over a weather strip. Short landscape ([compact]): map │ quick places │
/// the narrow media panel (the speed moves to the status bar, Task 6b).
///
/// Reads the cubits Home provides: [TelemetryCubit], `WeatherCubit`,
/// `MediaPlayerCubit`, `VolumeCubit`, plus the app-wide `MyVehicleCubit`,
/// `PlacesCubit` and `GeneralSettingsCubit`.
class AtlasContent extends StatelessWidget {
  const AtlasContent({
    required this.units,
    required this.onOpenMedia,
    required this.onOpenNavigation,
    required this.onOpenGarage,
    this.compact = false,
    this.onOpenMaps,
    this.tileProvider,
    this.launcher,
    super.key,
  });

  final UnitSystem units;
  final VoidCallback onOpenMedia;
  final VoidCallback onOpenNavigation;
  final VoidCallback onOpenGarage;

  /// Short landscape (`HomeLayout.compactLandscape`).
  final bool compact;

  /// Called after the map hand-off opened a maps app.
  final VoidCallback? onOpenMaps;

  /// Map tiles; `null` uses the network. Tests pass a fake.
  final TileProvider? tileProvider;

  /// Maps hand-off, injectable for tests; defaults to the DI-registered one.
  final MapsLauncher? launcher;

  /// Mockup 03's 14 px gap between the columns.
  static const double gap = AppSpacing.md + AppSpacing.xxs;

  /// Share of the width each side column takes in mockup 03 (330 of 1196).
  static const double _sideShare = 0.276;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        compact ? _compact(context, constraints) : _wide(context, constraints),
  );

  MapCard _map({double bottomInset = 0}) => MapCard(
    onOpenMaps: onOpenMaps ?? () {},
    tileProvider: tileProvider,
    launcher: launcher,
    bottomInset: bottomInset,
  );

  Widget _wide(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    // The left card stays under 300 dp inside, where "Where to?" is the
    // search alone (Home and Work are quick places below it).
    final left = (width * _sideShare).clamp(260.0, 330.0);
    final right = (width * _sideShare).clamp(260.0, 400.0);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: left,
          child: _PlacesCard(units: units, onOpenNavigation: onOpenNavigation),
        ),
        const SizedBox(width: gap),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _map(bottomInset: _CarCard.height + gap),
              Positioned(
                left: gap,
                right: gap,
                bottom: gap,
                child: _CarCard(onOpenGarage: onOpenGarage, launcher: launcher),
              ),
            ],
          ),
        ),
        const SizedBox(width: gap),
        SizedBox(
          width: right,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: HomeMediaPanel(onOpenMedia: onOpenMedia)),
              const SizedBox(height: gap),
              _WeatherStrip(units: units),
            ],
          ),
        ),
      ],
    );
  }

  Widget _compact(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    const compactGap = AppSpacing.sm + AppSpacing.xxs;
    // Under 300 dp "Where to?" is the search alone, not repeating the Home
    // and Work tiles below it.
    final placesWidth = (width * 0.28).clamp(200.0, 296.0);
    // 2×2 where the tiles keep a readable width, otherwise one column.
    final columns = placesWidth >= 290 ? 2 : 1;
    final rows = (4 / columns).ceil();
    final placesHeight = rows * 64.0 + (rows - 1) * compactGap;
    final showSearch = constraints.maxHeight >= placesHeight + 48 + compactGap;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _map()),
        const SizedBox(width: compactGap),
        SizedBox(
          width: placesWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showSearch) ...[
                DestinationBar(onOpenNavigation: onOpenNavigation, height: 48),
                const SizedBox(height: compactGap),
              ],
              QuickPlaces(columns: columns, launcher: launcher),
              // The speed card fills the rest of the column where it fits
              // (as in Atlas wide), scaled down rather than clipped.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, rest) => rest.maxHeight < _minSpeedHeight
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: Alignment.bottomCenter,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.bottomCenter,
                            child: SizedBox(
                              width: placesWidth,
                              child: _SpeedCard(units: units),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: compactGap),
        SizedBox(
          // Sized for the screen, as in the Hero short layout.
          width: HomeMetrics.compactMediaWidth(MediaQuery.sizeOf(context).width),
          child: HomeMediaPanel(onOpenMedia: onOpenMedia),
        ),
      ],
    );
  }

  /// Below this the short column leaves the speed card out (the status bar
  /// carries the speed there).
  static const double _minSpeedHeight = 90;
}

/// Left card: "Where to?", the quick places and, at its foot, GPS speed with
/// heading and trip.
class _PlacesCard extends StatelessWidget {
  const _PlacesCard({required this.units, required this.onOpenNavigation});

  final UnitSystem units;
  final VoidCallback onOpenNavigation;

  @override
  Widget build(BuildContext context) => _AtlasPanel(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DestinationBar(onOpenNavigation: onOpenNavigation),
        const SizedBox(height: AppSpacing.md),
        const QuickPlaces(columns: 2),
        const Spacer(),
        _SpeedCard(units: units),
      ],
    ),
  );
}

/// "SPEED · GPS", the speed, "km/h · NE" and the trip (mockup 03). Without
/// a fix the speed is a muted dash, the heading is left out and the reason
/// is shown (tappable when the driver can fix it).
class _SpeedCard extends StatelessWidget {
  const _SpeedCard({required this.units});

  final UnitSystem units;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return BlocBuilder<TelemetryCubit, TelemetryState>(
      builder: (context, state) {
        final live = state.isAvailable && state.fix != null;
        final mps = live ? state.speedMps : null;
        final speed = mps == null ? null : DashboardFormat.speed(mps, units).round();
        final heading = live ? state.headingDegrees : null;
        final unit = DashboardFormat.speedUnit(units);
        final problem = locationProblem(state);
        final fixable = switch (state.availability) {
          LocationAvailability.denied ||
          LocationAvailability.deniedForever ||
          LocationAvailability.serviceDisabled => true,
          _ => false,
        };
        final trip =
            '${DashboardFormat.distance(state.trip.distanceMeters, units)} · '
            '${DashboardFormat.tripTime(state.trip.movingTime)}';
        final muted = context.textStyles.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
        return Semantics(
          container: true,
          label: [
            if (speed == null) 'Speed unavailable' else 'Speed $speed $unit',
            if (heading != null && speed != null) 'heading ${DashboardFormat.cardinal(heading)}',
            ?problem,
            'Trip $trip',
          ].join('. '),
          excludeSemantics: problem == null || !fixable,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: AppRadius.xlAll,
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md + AppSpacing.xxs,
                AppSpacing.md,
                AppSpacing.md + AppSpacing.xxs,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(
                    children: [
                      Flexible(child: Eyebrow('Speed · GPS')),
                      SizedBox(width: AppSpacing.sm),
                      DemoBadge(),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        speed?.toString() ?? '—',
                        maxLines: 1,
                        style: AppTypography.numeral(
                          fontSize: 64,
                          fontWeight: FontWeight.w600,
                          color: speed == null
                              ? colors.onSurfaceVariant.withValues(alpha: 0.6)
                              : colors.onSurface,
                        ).copyWith(height: 1),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        flex: 2,
                        child: Text(
                          heading == null ? unit : '$unit · ${DashboardFormat.cardinal(heading)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: muted,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 3,
                        child: Text(
                          trip,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: muted,
                        ),
                      ),
                    ],
                  ),
                  if (problem != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    StatusChip(
                      icon: state.isAvailable
                          ? Icons.gps_not_fixed_rounded
                          : Icons.location_off_rounded,
                      label: problem,
                      dense: !fixable,
                      color: fixable ? context.semanticColors.warning : colors.onSurfaceVariant,
                      onTap: fixable ? context.read<TelemetryCubit>().resolve : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The car card floating at the foot of the map: a small picture of the car,
/// its name and paint (tap: Garage), and "Open in Maps" at the current fix.
class _CarCard extends StatelessWidget {
  const _CarCard({required this.onOpenGarage, this.launcher});

  final VoidCallback onOpenGarage;
  final MapsLauncher? launcher;

  /// Mockup 03: a 170 × 57 car plus 10 px padding; it holds a 56 dp button.
  static const double height = 76;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = context.watch<MyVehicleCubit>().state;
    final vehicle = state.vehicle;
    final title = vehicle?.title ?? 'Not set up';
    final detail = vehicle == null
        ? 'Open Garage'
        : vehicle.usesPhoto
        ? 'Your photo'
        : vehicle.paintName ?? 'Illustration';
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          // Mockup 03's glass card: s2 at 80 % over the map.
          color: colors.surfaceContainer.withValues(alpha: 0.8),
          borderRadius: AppRadius.xlAll,
          border: Border.all(color: colors.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: context.semanticColors.panelShadow,
              offset: HeroSurface.panelShadowOffset,
              blurRadius: HeroSurface.panelShadowBlur,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md + AppSpacing.xxs,
            vertical: AppSpacing.sm + AppSpacing.xxs,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: vehicle == null
                          ? 'Vehicle not set up. Open Garage'
                          : '$title, $detail. Open Garage',
                      excludeSemantics: true,
                      child: InkWell(
                        onTap: onOpenGarage,
                        borderRadius: AppRadius.lgAll,
                        child: LayoutBuilder(
                          builder: (context, inner) {
                            // The name keeps about 120 dp; the car takes
                            // the rest, up to mockup 03's 170 dp.
                            final carWidth = (inner.maxWidth - 120).clamp(0.0, 170.0);
                            return Row(
                              children: [
                                if (carWidth >= 80) ...[
                                  SizedBox(
                                    width: carWidth,
                                    child: !state.loaded
                                        ? const SizedBox.expand()
                                        : VehiclePreview(
                                            vehicle: vehicle,
                                            showPlatform: false,
                                            placeholder: const VehicleArtwork(
                                              bodyStyle: VehicleBodyStyle.hatchback,
                                              showPlatform: false,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: AppSpacing.md + AppSpacing.xxs),
                                ],
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.textStyles.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: colors.onSurface,
                                        ),
                                      ),
                                      Text(
                                        detail,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.textStyles.bodySmall?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _OpenInMaps(launcher: launcher, labelled: constraints.maxWidth >= 300),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// "➤ Open in Maps": the current fix in the default maps app. Disabled
/// until there is a fix (nothing to show yet).
class _OpenInMaps extends StatelessWidget {
  const _OpenInMaps({required this.launcher, required this.labelled});

  final MapsLauncher? launcher;
  final bool labelled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasFix = context.select((TelemetryCubit c) => c.state.fix != null);
    final tint = hasFix ? colors.onSurface : colors.onSurface.withValues(alpha: 0.38);
    return Semantics(
      button: true,
      enabled: hasFix,
      label: hasFix ? 'Open in Maps' : 'Open in Maps. No location yet',
      excludeSemantics: true,
      child: InkWell(
        onTap: hasFix ? () => _open(context) : null,
        borderRadius: AppRadius.pillAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
            minWidth: AppSpacing.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + AppSpacing.xxs,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: AppRadius.pillAll,
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.navigation_rounded, size: 16, color: hasFix ? colors.primary : tint),
                  if (labelled) ...[
                    const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
                    Text(
                      'Open in Maps',
                      maxLines: 1,
                      style: context.textStyles.bodyMedium?.copyWith(fontSize: 14, color: tint),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final fix = context.read<TelemetryCubit>().state.fix;
    if (fix == null) return;
    await handOffToMaps(
      context,
      (l, app) => l.showLocation(fix.latitude, fix.longitude, preferred: app),
      launcher: launcher,
    );
  }
}

/// "🌧 26°C Showers" under the media panel (mockup 03). Without a report it
/// shows a dash and why; a tap retries or asks for location where that helps.
class _WeatherStrip extends StatelessWidget {
  const _WeatherStrip({required this.units});

  final UnitSystem units;

  /// Mockup 03's one-line weather card.
  static const double height = 72;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = context.watch<WeatherCubit>().state;
    final report = state.report;
    final (IconData icon, Color tint) = report == null
        ? (Icons.cloud_rounded, colors.onSurfaceVariant)
        : weatherIcon(report, context);
    final temperature = report == null
        ? '—'
        : '${DashboardFormat.temperature(report.temperatureC, units)}'
              '${units == UnitSystem.metric ? 'C' : 'F'}';
    final detail = report != null
        ? weatherConditionLabel(report.condition)
        : switch (state.status) {
            WeatherStatus.locationUnavailable => 'Needs location · tap',
            WeatherStatus.failed => 'Unavailable · tap to retry',
            _ => 'Checking weather…',
          };
    return SizedBox(
      height: height,
      child: _AtlasPanel(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        onTap: switch (state.status) {
          WeatherStatus.failed => context.read<WeatherCubit>().refresh,
          WeatherStatus.locationUnavailable => context.read<TelemetryCubit>().resolve,
          _ => null,
        },
        semanticLabel: report == null ? 'Weather. $detail' : 'Weather $temperature, $detail',
        child: Row(
          children: [
            Icon(icon, size: 28, color: tint),
            const SizedBox(width: AppSpacing.md),
            Text(
              temperature,
              maxLines: 1,
              style: AppTypography.numeral(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: report == null ? colors.onSurfaceVariant : colors.onSurface,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
            const DemoBadge(),
          ],
        ),
      ),
    );
  }
}

/// Mockup 03's `.panel`: a flat s2 surface (white by day) with a hairline
/// border and, by day, the soft panel shadow. Inner tiles sit on s3.
class _AtlasPanel extends StatelessWidget {
  const _AtlasPanel({required this.child, required this.padding, this.onTap, this.semanticLabel});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: AppRadius.xlAll,
            border: Border.all(color: colors.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: context.semanticColors.panelShadow,
                offset: HeroSurface.panelShadowOffset,
                blurRadius: HeroSurface.panelShadowBlur,
              ),
            ],
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.xlAll,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
