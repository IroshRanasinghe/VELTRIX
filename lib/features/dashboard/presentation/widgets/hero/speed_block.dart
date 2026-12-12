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

/// GPS speed with its unit, then heading, trip distance and drive time.
///
/// Every value comes from the device location provider. Without a fix the
/// number is a muted "—" and a chip says why, and fixes it when tapped.
/// Nothing is estimated or simulated here.
class SpeedBlock extends StatelessWidget {
  const SpeedBlock({
    required this.units,
    required this.onOpenDrivingMode,
    this.maxSpeedFontSize = 124,
    super.key,
  });

  final UnitSystem units;
  final VoidCallback onOpenDrivingMode;

  /// Speed numeral size when there is room; it shrinks to fit otherwise.
  final double maxSpeedFontSize;

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<TelemetryCubit>();
    final state = telemetry.state;
    final colors = context.colors;
    final speedMps = state.isAvailable && state.fix != null ? state.speedMps : null;
    final speed = speedMps == null ? null : DashboardFormat.speed(speedMps, units).round();
    final unit = DashboardFormat.speedUnit(units);
    final problem = locationProblem(state) ?? (speedMps == null ? 'Waiting for GPS speed…' : null);

    // Denied or switched off: the user can fix it, so the chip is a button.
    final fixable = switch (state.availability) {
      LocationAvailability.denied ||
      LocationAvailability.deniedForever ||
      LocationAvailability.serviceDisabled => true,
      _ => false,
    };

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
                  Row(
                    children: [
                      Flexible(child: Eyebrow('Speed · GPS', color: colors.primary)),
                      const SizedBox(width: AppSpacing.sm),
                      const DemoBadge(),
                    ],
                  ),
                  Flexible(
                    child: Semantics(
                      button: true,
                      label: speed == null
                          ? 'Speed unavailable. ${problem ?? ''}'
                          : 'Speed $speed $unit. Open driving mode',
                      excludeSemantics: true,
                      child: InkWell(
                        onTap: onOpenDrivingMode,
                        borderRadius: AppRadius.mdAll,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                speed?.toString() ?? '—',
                                style: AppTypography.numeral(
                                  fontSize: maxSpeedFontSize,
                                  fontWeight: FontWeight.w600,
                                  color: speed == null
                                      ? colors.onSurfaceVariant.withValues(alpha: 0.6)
                                      : colors.onSurface,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                unit,
                                style: AppTypography.numeral(
                                  fontSize: maxSpeedFontSize * 0.22,
                                  fontWeight: FontWeight.w500,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (problem != null) ...[
              StatusChip(
                icon: state.isAvailable ? Icons.gps_not_fixed_rounded : Icons.location_off_rounded,
                label: problem,
                color: fixable ? context.semanticColors.warning : colors.onSurfaceVariant,
                onTap: fixable ? telemetry.resolve : null,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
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
        child: Row(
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
                semantic: 'Drive time ${DashboardFormat.duration(trip.movingTime)}',
                value: [(DashboardFormat.duration(trip.movingTime), false)],
              ),
            ),
            if (showReset)
              IconButton(
                tooltip: 'Reset trip',
                icon: const Icon(Icons.restart_alt_rounded),
                onPressed: () => _confirmReset(context),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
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
