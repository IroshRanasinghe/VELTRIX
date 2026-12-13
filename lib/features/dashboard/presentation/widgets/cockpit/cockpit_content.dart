import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../app/theme/app_typography.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../media/domain/entities/media_session.dart';
import '../../../../media/presentation/bloc/media_player_cubit.dart';
import '../../../../media/presentation/bloc/volume_cubit.dart';
import '../../../../media/presentation/widgets/media_common.dart';
import '../../../../media/presentation/widgets/player_controls.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../../../settings/presentation/bloc/ui_preferences_cubit.dart';
import '../../../../vehicle/domain/entities/vehicle_catalogue.dart';
import '../../../../vehicle/presentation/bloc/my_vehicle_cubit.dart';
import '../../../../vehicle/presentation/widgets/vehicle_artwork.dart';
import '../../../../vehicle/presentation/widgets/vehicle_preview.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../bloc/weather_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../dashboard_panel.dart';
import '../home_common.dart';
import '../weather_presentation.dart';
import 'speed_gauge.dart';

/// The Cockpit Home content (mockup 04): instrument-style, speed first.
///
/// Fills the area right of the rail and under the status bar; the caller
/// adds the page padding. Wide: the gauge (about 420 dp) beside the car on
/// its turntable with TRIP / DRIVING / WEATHER under it, and a full-width
/// now-playing strip below. Short landscape ([compact]): a smaller gauge
/// beside the car stacked over the strip. There is no tile area.
///
/// Reads the cubits Home provides: `TelemetryCubit`, `WeatherCubit`,
/// `MediaPlayerCubit`, `VolumeCubit`, plus the app-wide `MyVehicleCubit` and
/// `UiPreferencesCubit` (speed-coloured gauge).
class CockpitContent extends StatelessWidget {
  const CockpitContent({
    required this.units,
    required this.onOpenMedia,
    required this.onOpenGarage,
    this.compact = false,
    super.key,
  });

  final UnitSystem units;
  final VoidCallback onOpenMedia;
  final VoidCallback onOpenGarage;

  /// Short landscape (`HomeLayout.compactLandscape`).
  final bool compact;

  /// Mockup 04's gauge diameter, and the brief's short-landscape size.
  static const double gaugeSize = 420;
  static const double compactGaugeSize = 300;

  @override
  Widget build(BuildContext context) {
    final coloured = context.select((UiPreferencesCubit c) => c.state.speedColouredGauge);
    final gauge = TelemetrySpeedGauge(units: units, coloured: coloured);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        if (compact) {
          const gap = AppSpacing.sm + AppSpacing.xxs;
          final side = math.min(compactGaugeSize, math.min(height, width * 0.38));
          return Row(
            children: [
              SizedBox.square(dimension: side, child: gauge),
              const SizedBox(width: gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _CarStage(units: units, onOpenGarage: onOpenGarage, compact: true),
                    ),
                    const SizedBox(height: gap),
                    SizedBox(
                      height: CockpitNowPlayingStrip.compactHeight,
                      child: CockpitNowPlayingStrip(onOpenMedia: onOpenMedia, compact: true),
                    ),
                  ],
                ),
              ),
            ],
          );
        }
        const gap = AppSpacing.md;
        final top = height - CockpitNowPlayingStrip.height - gap;
        final side = math.min(gaugeSize, math.min(top, width * 0.4));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                children: [
                  SizedBox.square(dimension: side, child: gauge),
                  const SizedBox(width: gap),
                  Expanded(
                    child: _CarStage(units: units, onOpenGarage: onOpenGarage),
                  ),
                ],
              ),
            ),
            const SizedBox(height: gap),
            SizedBox(
              height: CockpitNowPlayingStrip.height,
              child: CockpitNowPlayingStrip(onOpenMedia: onOpenMedia),
            ),
          ],
        );
      },
    );
  }
}

/// The car on the turntable ring with TRIP / DRIVING / WEATHER under it.
/// Tapping the car opens the Garage.
class _CarStage extends StatelessWidget {
  const _CarStage({required this.units, required this.onOpenGarage, this.compact = false});

  final UnitSystem units;
  final VoidCallback onOpenGarage;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MyVehicleCubit>().state;
    final vehicle = state.vehicle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: vehicle == null
                ? 'Vehicle not set up. Generic illustration. Open Garage'
                : '${vehicle.title}, ${vehicle.year}. Open Garage',
            excludeSemantics: true,
            child: InkWell(
              onTap: onOpenGarage,
              borderRadius: AppRadius.lgAll,
              child: !state.loaded
                  ? const SizedBox.expand()
                  : VehiclePreview(
                      vehicle: vehicle,
                      placeholder: const VehicleArtwork(bodyStyle: VehicleBodyStyle.hatchback),
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs + AppSpacing.xxs),
        _Stats(units: units, compact: compact),
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.units, required this.compact});

  final UnitSystem units;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final trip = context.select((TelemetryCubit c) => c.state.trip);
    final hasFix = context.select((TelemetryCubit c) => c.state.fix != null);
    final report = context.select((WeatherCubit c) => c.state.report);
    // Driving time is the trip computer's real moving time; with no fix and
    // nothing recorded there is no trip to time.
    final driving = !hasFix && trip.movingTime == Duration.zero
        ? '—'
        : _hoursMinutes(trip.movingTime);
    final valueSize = compact ? 22.0 : 28.0;
    TextStyle value([Color? color]) => AppTypography.numeral(
      fontSize: valueSize,
      fontWeight: FontWeight.w600,
      color: color ?? colors.onSurface,
    );
    final Widget weather;
    if (report == null) {
      weather = Text('—', style: value(colors.onSurfaceVariant));
    } else {
      final (icon, tint) = weatherIcon(report, context);
      weather = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(DashboardFormat.temperature(report.temperatureC, units), style: value()),
          const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
          Icon(icon, size: valueSize * 0.85, color: tint),
        ],
      );
    }
    final distance = DashboardFormat.distance(trip.distanceMeters, units);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Stat(
            label: 'Trip',
            semantic: 'Trip $distance',
            child: Text(distance, style: value()),
          ),
          const SizedBox(width: AppSpacing.xl + AppSpacing.sm - AppSpacing.xxs),
          _Stat(
            label: 'Driving',
            semantic: driving == '—' ? 'Driving time unavailable' : 'Driving time $driving',
            child: Text(driving, style: value(driving == '—' ? colors.onSurfaceVariant : null)),
          ),
          const SizedBox(width: AppSpacing.xl + AppSpacing.sm - AppSpacing.xxs),
          _Stat(
            label: 'Weather',
            semantic: report == null
                ? 'Weather unavailable'
                : 'Weather ${DashboardFormat.temperature(report.temperatureC, units)}, '
                      '${weatherConditionLabel(report.condition)}',
            child: weather,
          ),
        ],
      ),
    );
  }

  /// `0:42`, as mockup 04 shows driving time.
  static String _hoursMinutes(Duration d) =>
      '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.semantic, required this.child});

  final String label;
  final String semantic;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semantic,
    excludeSemantics: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Eyebrow(label), child],
    ),
  );
}

/// The full-width now-playing strip (mockup 04): art, "NOW PLAYING", title
/// and source, previous / play / next, then the media volume slider where
/// the platform lets VELTRIX change it, otherwise the real playback
/// progress. Nothing playing: the honest empty state with its one action.
class CockpitNowPlayingStrip extends StatelessWidget {
  const CockpitNowPlayingStrip({required this.onOpenMedia, this.compact = false, super.key});

  final VoidCallback onOpenMedia;
  final bool compact;

  /// Mockup 04's strip height; the short-landscape strip fits a 72 dp Play.
  static const double height = 96;
  static const double compactHeight = 80;

  /// The read-only progress bar shown when volume can't be controlled.
  static const Key progressKey = Key('cockpit-progress');

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MediaPlayerCubit>().state;
    final session = state.current;
    final empty = session == null || !session.hasTrack && !session.isPlaying;
    return DashboardPanel(
      onTap: onOpenMedia,
      semanticLabel: empty
          ? 'Media'
          : 'Now playing ${session.title ?? session.appName}'
                '${session.artist == null ? '' : ' by ${session.artist}'}',
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.md : AppSpacing.lg + AppSpacing.xxs,
      ),
      child: empty
          ? _StripEmpty(access: state.access, onOpenMedia: onOpenMedia)
          : _StripPlaying(session: session, compact: compact),
    );
  }
}

class _StripPlaying extends StatelessWidget {
  const _StripPlaying({required this.session, required this.compact});

  final MediaSession session;
  final bool compact;

  /// Mockup 04: 66 dp art, a 74 dp Play (72 dp, the Media Center minimum,
  /// on short screens).
  static const double _art = 66;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final volume = context.select((VolumeCubit c) => c.state.status);
    final play = compact ? TransportControls.minPlaySize : 74.0;
    // Exactly the three transport buttons (TransportControls' own sizing),
    // so Shuffle and Like give way in the strip.
    final secondary = math.max(AppSpacing.minTouchTarget, play * 72 / 92).roundToDouble();
    final controlsWidth = (play + secondary * 2 + play * 18 / 92 * 2).ceilToDouble() + 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final showArt = width >= 480;
        final showSlot = width >= 640;
        final art = math.min(_art, constraints.maxHeight - AppSpacing.md);
        final titles = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Flexible(child: Eyebrow('Now playing')),
                SizedBox(width: AppSpacing.sm),
                DemoBadge(),
              ],
            ),
            Text(
              session.title ?? session.appName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (!compact)
              Text(
                [?session.artist, session.appName].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
          ],
        );
        final Widget slot;
        if (volume != null && volume.adjustable) {
          slot = const VolumeBar();
        } else if (!session.isLive && session.position != null) {
          slot = _Progress(key: CockpitNowPlayingStrip.progressKey, session: session);
        } else {
          slot = const SizedBox.shrink();
        }
        return Row(
          children: [
            if (showArt) ...[
              SizedBox.square(
                dimension: art,
                child: MediaArtwork(session: session),
              ),
              const SizedBox(width: AppSpacing.lg),
            ],
            if (showSlot)
              SizedBox(width: (width * 0.22).clamp(140.0, 260.0), child: titles)
            else
              Expanded(child: titles),
            const SizedBox(width: AppSpacing.md),
            SizedBox(
              width: controlsWidth,
              child: TransportControls(session: session, playSize: play),
            ),
            if (showSlot) ...[
              const SizedBox(width: AppSpacing.md + AppSpacing.xxs),
              Expanded(child: slot),
            ],
          ],
        );
      },
    );
  }
}

/// Where the track is, read-only (the Media Center seeks).
class _Progress extends StatelessWidget {
  const _Progress({required this.session, super.key});

  final MediaSession session;

  @override
  Widget build(BuildContext context) => PlaybackTicker(
    session: session,
    builder: (context, _) {
      final progress = session.progressAt(DateTime.now()) ?? 0;
      return Semantics(
        label: 'Playback ${(progress * 100).round()}%',
        excludeSemantics: true,
        child: ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            color: context.colors.primary,
            backgroundColor: context.colors.surfaceContainerHighest,
          ),
        ),
      );
    },
  );
}

/// Nothing to control: says why and offers the one action that helps (the
/// same messages as the Home media panel).
class _StripEmpty extends StatelessWidget {
  const _StripEmpty({required this.access, required this.onOpenMedia});

  final MediaAccess? access;
  final VoidCallback onOpenMedia;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, title, body, action, onAction) = switch (access) {
      null => (Icons.hourglass_empty_rounded, 'Checking media…', null, null, null),
      MediaAccess.needsPermission => (
        Icons.notifications_active_rounded,
        'Connect your music',
        'Allow notification access so VELTRIX can show and control what is playing.',
        'Allow access',
        context.read<MediaPlayerCubit>().openAccessSettings,
      ),
      MediaAccess.unsupported => (
        Icons.music_off_rounded,
        'Media control unavailable',
        'This device does not share other apps’ playback.',
        'Open Media',
        onOpenMedia,
      ),
      MediaAccess.granted => (
        Icons.music_note_rounded,
        'Nothing playing',
        'Start music in your player app.',
        'Open Media',
        onOpenMedia,
      ),
    };
    return Row(
      children: [
        Icon(icon, size: 32, color: colors.onSurfaceVariant),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.titleMedium,
              ),
              if (body != null)
                Text(
                  body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
            ],
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: AppSpacing.md),
          FilledButton.tonal(onPressed: () => onAction?.call(), child: Text(action)),
        ],
      ],
    );
  }
}
