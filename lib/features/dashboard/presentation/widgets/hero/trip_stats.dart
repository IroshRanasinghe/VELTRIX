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

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<TelemetryCubit>();
    final state = telemetry.state;
    final noFix = !state.isAvailable || state.fix == null;
    final heading = noFix ? null : state.headingDegrees;
    final trip = noFix ? null : DashboardFormat.distance(state.trip.distanceMeters, units);
    final driving = noFix ? null : DashboardFormat.duration(state.trip.movingTime);
    final items = [
      ('Trip', trip ?? '—'),
      if (driving != null) ('Driving', driving),
      ('Heading', heading == null ? '—' : DashboardFormat.cardinal(heading)),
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
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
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
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    mainAxisSize: MainAxisSize.min,
    children: [
      Eyebrow(label),
      Text(
        value,
        maxLines: 1,
        style: AppTypography.numeral(
          fontSize: HeroTripStats.valueSize,
          color: context.colors.onSurface,
        ),
      ),
    ],
  );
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
