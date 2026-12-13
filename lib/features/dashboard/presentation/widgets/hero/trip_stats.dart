import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../app/theme/app_typography.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../home_common.dart';

/// The hero's trip computer, top right (mockup 02): Trip, Driving and
/// Heading, right-aligned.
///
/// Without a GPS fix (mockup 05) the row dims, Trip and Heading show `—`
/// and Driving is left out. Tapping offers to reset the trip.
class HeroTripStats extends StatelessWidget {
  const HeroTripStats({required this.units, super.key});

  final UnitSystem units;

  /// Mockup 02: `.num` values at 26 px, 22 px apart, dimmed to 50 %
  /// without a fix.
  static const double valueSize = 26;
  static const double noFixOpacity = 0.5;

  /// Mockup 05's 26 px dash, drawn as a bar of this thickness.
  static const double dashThickness = 3;

  /// The bar drawn for a missing value, for tests.
  static const missingKey = ValueKey('trip-missing');

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<TelemetryCubit>();
    final state = telemetry.state;
    final noFix = !state.isAvailable || state.fix == null;
    final heading = noFix ? null : state.headingDegrees;
    final trip = noFix ? null : DashboardFormat.distance(state.trip.distanceMeters, units);
    final driving = noFix ? null : DashboardFormat.tripTime(state.trip.movingTime);
    final items = [
      ('Trip', trip),
      if (driving != null) ('Driving', driving),
      ('Heading', heading == null ? null : DashboardFormat.cardinal(heading)),
    ];
    final semantics = [
      'Trip ${trip ?? 'unavailable'}',
      if (driving != null) 'driving $driving',
      heading == null
          ? 'heading unavailable'
          : 'heading ${DashboardFormat.cardinal(heading)} ${DashboardFormat.heading(heading)}',
    ].join(', ');
    return Tooltip(
      message: 'Reset trip',
      child: Semantics(
        button: true,
        label: '$semantics. Reset trip',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => confirmTripReset(context, telemetry.resetTrip),
          borderRadius: AppRadius.mdAll,
          // The hit box keeps its touch size; only the content scales down
          // when the hero is narrow.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topRight,
              child: Opacity(
                opacity: noFix ? noFixOpacity : 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (index, (label, value)) in items.indexed) ...[
                      if (index > 0) const SizedBox(width: AppSpacing.xl),
                      _Stat(label: label, value: value),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;

  /// `null` draws a dash bar (mockup 05: a 26 px `—`).
  final String? value;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.numeral(
      fontSize: HeroTripStats.valueSize,
      color: context.colors.onSurface,
    );
    final value = this.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Eyebrow(label),
        if (value != null)
          Text(value, maxLines: 1, style: style)
        else
          // Same line box as a value, with the bar where a dash sits.
          SizedBox(
            height:
                MediaQuery.textScalerOf(context).scale(HeroTripStats.valueSize) *
                (style.height ?? 1.2),
            child: Align(
              alignment: const Alignment(1, 0.1),
              widthFactor: 1,
              child: Container(
                key: HeroTripStats.missingKey,
                width: HeroTripStats.valueSize,
                height: HeroTripStats.dashThickness,
                color: context.colors.onSurface,
              ),
            ),
          ),
      ],
    );
  }
}

/// The phone hero's trip lines, bottom right (mockup 26): heading over
/// trip distance · drive time, small and muted. `—` without a fix (and
/// heading `—` while parked). Tapping offers to reset the trip.
class HeroTripLine extends StatelessWidget {
  const HeroTripLine({required this.units, super.key});

  final UnitSystem units;

  /// Mockup 26: 12 px (×1.3 on a 390 dp phone).
  static const double textSize = 15;

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<TelemetryCubit>();
    final state = telemetry.state;
    final noFix = !state.isAvailable || state.fix == null;
    final heading = noFix ? null : state.headingDegrees;
    final headingText = heading == null
        ? '—'
        : '${DashboardFormat.cardinal(heading)} ${(heading % 360).round()}°';
    final tripText = noFix
        ? '—'
        : '${DashboardFormat.distance(state.trip.distanceMeters, units)} · '
              '${DashboardFormat.tripTime(state.trip.movingTime)}';
    final style = context.textStyles.bodySmall?.copyWith(
      fontSize: textSize,
      color: context.colors.onSurfaceVariant,
    );
    return Tooltip(
      message: 'Reset trip',
      child: Semantics(
        button: true,
        label:
            '${heading == null ? 'Heading unavailable' : 'Heading $headingText'}, '
            '${noFix ? 'trip unavailable' : 'trip $tripText'}. Reset trip',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => confirmTripReset(context, telemetry.resetTrip),
          borderRadius: AppRadius.mdAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Align(
              alignment: Alignment.bottomRight,
              widthFactor: 1,
              heightFactor: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(headingText, maxLines: 1, style: style),
                  Text(tripText, maxLines: 1, style: style),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks before zeroing the trip distance and drive time.
Future<void> confirmTripReset(BuildContext context, VoidCallback onReset) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Reset trip?'),
      content: const Text('Trip distance and drive time start again from zero.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
      ],
    ),
  );
  if (confirmed ?? false) onReset();
}
