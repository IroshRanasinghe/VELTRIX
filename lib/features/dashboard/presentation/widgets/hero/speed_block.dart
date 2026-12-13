import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../app/theme/app_typography.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../../domain/entities/location_fix.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../home_common.dart';
import '../location_status.dart';
import 'trip_stats.dart';

/// GPS speed with its unit, then (unless [headline]) heading, trip
/// distance and drive time.
///
/// Every value comes from the device location provider. Without a fix the
/// number is a muted "—" and a chip says why and fixes it, or opens the
/// Status screen ("No GPS fix · Check status ›", mockup 05). Nothing is
/// estimated or simulated here.
class SpeedBlock extends StatelessWidget {
  const SpeedBlock({
    required this.units,
    required this.onOpenDrivingMode,
    required this.onOpenStatus,
    this.maxSpeedFontSize = 124,
    this.headline = false,
    this.showLabel = true,
    super.key,
  });

  final UnitSystem units;
  final VoidCallback onOpenDrivingMode;

  /// Opens Vehicle & device status, where GPS problems are explained.
  final VoidCallback onOpenStatus;

  /// Speed numeral size when there is room; it shrinks to fit otherwise.
  final double maxSpeedFontSize;

  /// The wide hero's top-left block (mockup 02): label, number and chip
  /// only, at their natural height. The trip computer sits elsewhere.
  final bool headline;

  /// The "SPEED · GPS" eyebrow above a [headline] number. The phone card
  /// (mockup 26) draws the number alone; a DEMO DATA badge still shows.
  final bool showLabel;

  /// The reason chip's touch target, for tests.
  static const statusChipKey = ValueKey('speed-status-chip');

  /// The muted bar drawn instead of a number, for tests.
  static const missingKey = ValueKey('speed-missing');

  /// The headline number's line height (mockup 02: `line-height: .8`).
  static const double headlineLineHeight = 0.8;

  /// Mockup 05: the missing number's bar, relative to the numeral size.
  static const double _dashThickness = 0.1;

  /// With the bar, the unit sits this far (× numeral size) above the line
  /// box's bottom (mockup 05: KM/H centred ≈ 30 px below the bar).
  static const double _unitLift = 0.075;

  /// Mockup 02: the numeral is drawn this share of its size higher than
  /// Flutter places it in a 0.8 line box.
  static const double _headlineRise = 0.12;

  /// Mockup 05: `.chip { margin-top: 10px }`.
  static const double _chipGap = 10;

  /// Mockup 05: the missing number is drawn at half opacity.
  static const double _missingOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<TelemetryCubit>();
    final state = telemetry.state;
    final colors = context.colors;
    final hasFix = state.isAvailable && state.fix != null;
    final speedMps = hasFix ? state.speedMps : null;
    final speed = speedMps == null ? null : DashboardFormat.speed(speedMps, units).round();
    final unit = DashboardFormat.speedUnit(units).toUpperCase();
    final chip = _chip(context, state, hasFix: hasFix, hasSpeed: speedMps != null);
    const label = Row(
      children: [
        Flexible(child: Eyebrow('Speed · GPS')),
        SizedBox(width: AppSpacing.sm),
        DemoBadge(),
      ],
    );
    final number = Semantics(
      button: true,
      label: speed == null
          ? 'Speed unavailable. ${chip?.label ?? ''}'
          : 'Speed $speed $unit. Open driving mode',
      excludeSemantics: true,
      child: InkWell(
        onTap: onOpenDrivingMode,
        borderRadius: AppRadius.mdAll,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            // The bar has no text baseline: align bottoms and lift the unit
            // to where the number's baseline would be.
            crossAxisAlignment: speed == null
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              if (speed == null)
                // Mockup 05: a muted bar one em wide, not a glyph that could
                // read as a number.
                SizedBox(
                  width: maxSpeedFontSize,
                  height:
                      MediaQuery.textScalerOf(context).scale(maxSpeedFontSize) *
                      (headline ? headlineLineHeight : 1),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      key: missingKey,
                      width: maxSpeedFontSize,
                      height: maxSpeedFontSize * _dashThickness,
                      color: colors.onSurfaceVariant.withValues(alpha: _missingOpacity),
                    ),
                  ),
                )
              else
                Text(
                  '$speed',
                  style: AppTypography.numeral(
                    fontSize: maxSpeedFontSize,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ).copyWith(height: headline ? headlineLineHeight : null),
                ),
              SizedBox(width: speed == null ? AppSpacing.xs : AppSpacing.sm),
              Padding(
                padding: EdgeInsets.only(bottom: speed == null ? maxSpeedFontSize * _unitLift : 0),
                child: Text(
                  unit,
                  style: headline
                      // Mockup 02: a muted, letter-spaced "KM/H" in the body face.
                      ? context.textStyles.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          letterSpacing: 2,
                        )
                      : AppTypography.numeral(
                          fontSize: maxSpeedFontSize * 0.22,
                          fontWeight: FontWeight.w500,
                          color: colors.onSurfaceVariant,
                        ).copyWith(letterSpacing: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (headline) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLabel) label else const DemoBadge(),
          // CSS centres a glyph's whole content area in a line box shorter
          // than the font, so mockup 02's numeral rises into the space
          // above it; shift the painted number the same way (layout and
          // tap target stay put).
          if (speed == null)
            number
          else
            Transform.translate(
              offset: Offset(0, -maxSpeedFontSize * _headlineRise),
              child: number,
            ),
          if (chip != null) ...[
            const SizedBox(height: _chipGap),
            Align(alignment: Alignment.centerLeft, child: chip),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final roomy = constraints.maxHeight >= 230;
        final showStats = constraints.maxHeight >= 150;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The label rides with the number, centred in the free space.
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label,
                  Flexible(child: number),
                ],
              ),
            ),
            ?chip,
            if (showStats)
              _Stats(
                state: state,
                units: units,
                showReset: roomy && constraints.maxWidth >= 260,
                onReset: telemetry.resetTrip,
              ),
          ],
        );
      },
    );
  }

  /// Why there is no number, and the tap that helps; `null` with a speed.
  _ReasonChip? _chip(
    BuildContext context,
    TelemetryState state, {
    required bool hasFix,
    required bool hasSpeed,
  }) {
    final warning = context.semanticColors.warning;
    final muted = context.colors.onSurfaceVariant;
    return switch (state.availability) {
      // Denied or switched off: the user can fix it here.
      LocationAvailability.denied ||
      LocationAvailability.deniedForever ||
      LocationAvailability.serviceDisabled => _ReasonChip(
        icon: Icons.location_off_rounded,
        label: locationProblem(state)!,
        color: warning,
        onTap: context.read<TelemetryCubit>().resolve,
      ),
      LocationAvailability.unsupported => _ReasonChip(
        icon: Icons.location_off_rounded,
        label: 'GPS not available · Check status ›',
        color: muted,
        onTap: onOpenStatus,
      ),
      _ when !hasFix => _ReasonChip(
        icon: Icons.circle,
        iconSize: 10,
        label: 'No GPS fix · Check status ›',
        color: warning,
        onTap: onOpenStatus,
      ),
      _ when !hasSpeed => _ReasonChip(
        icon: Icons.speed_rounded,
        label: 'Waiting for GPS speed…',
        color: muted,
      ),
      _ => null,
    };
  }
}

/// A [StatusChip]-styled reason with a full-size (56 dp tall) tap target
/// around the slimmer pill (mockup `.chip`).
class _ReasonChip extends StatelessWidget {
  const _ReasonChip({
    required this.icon,
    required this.label,
    required this.color,
    this.iconSize = 18,
    this.onTap,
  });

  final IconData icon;
  final double iconSize;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pill = DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.surfaceContainerHigh,
        shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + AppSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 18,
              child: Icon(icon, size: iconSize, color: color),
            ),
            const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textStyles.labelMedium?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      button: onTap != null,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        key: SpeedBlock.statusChipKey,
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
          child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: pill),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({
    required this.state,
    required this.units,
    required this.showReset,
    required this.onReset,
  });

  final TelemetryState state;
  final UnitSystem units;
  final bool showReset;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final heading = state.headingDegrees;
    final trip = state.trip;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        // The gap keeps the scaled-down values apart on short units.
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: _Stat(
                label: 'Heading',
                semantic: heading == null
                    ? 'Heading unavailable'
                    : 'Heading ${DashboardFormat.cardinal(heading)} '
                          '${DashboardFormat.heading(heading)}',
                value: heading == null
                    ? const [('—', false)]
                    : [
                        (DashboardFormat.cardinal(heading), false),
                        (DashboardFormat.heading(heading), true),
                      ],
              ),
            ),
            Expanded(
              child: _Stat(
                label: 'Trip',
                semantic: 'Trip ${DashboardFormat.distance(trip.distanceMeters, units)}',
                value: [(DashboardFormat.distance(trip.distanceMeters, units), false)],
              ),
            ),
            Expanded(
              child: _Stat(
                label: 'Drive time',
                semantic: 'Drive time ${DashboardFormat.tripTime(trip.movingTime)}',
                value: [(DashboardFormat.tripTime(trip.movingTime), false)],
              ),
            ),
            if (showReset)
              IconButton(
                tooltip: 'Reset trip',
                icon: const Icon(Icons.restart_alt_rounded),
                onPressed: () => confirmTripReset(context, onReset),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.semantic});

  final String label;

  /// Value parts; `true` parts are shown muted (e.g. degrees after "E").
  final List<(String, bool)> value;
  final String semantic;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: semantic,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                for (final (index, (text, muted)) in value.indexed) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.xs),
                  Text(
                    text,
                    style: AppTypography.numeral(
                      fontSize: muted ? 20 : 28,
                      color: muted ? colors.onSurfaceVariant : colors.onSurface,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textStyles.labelSmall,
          ),
        ],
      ),
    );
  }
}
