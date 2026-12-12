import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../dashboard_panel.dart';

/// Trip computer from GPS: distance, drive time, average and top speed.
class TripCard extends StatelessWidget {
  const TripCard({required this.units, this.onOpenVehicle, super.key});

  final UnitSystem units;

  /// Opens the vehicle module (diagnostics, OBD2).
  final VoidCallback? onOpenVehicle;

  @override
  Widget build(BuildContext context) {
    final telemetry = context.watch<TelemetryCubit>();
    final trip = telemetry.state.trip;
    final unit = DashboardFormat.speedUnit(units);
    final metrics = [
      ('Distance', DashboardFormat.distance(trip.distanceMeters, units)),
      ('Drive time', DashboardFormat.duration(trip.movingTime)),
      ('Avg speed', '${DashboardFormat.speed(trip.averageSpeedMps, units).round()} $unit'),
      ('Top speed', '${DashboardFormat.speed(trip.maxSpeedMps, units).round()} $unit'),
    ];
    return DashboardPanel(
      onTap: onOpenVehicle,
      semanticLabel: 'Trip. ${metrics.map((m) => '${m.$1} ${m.$2}').join(', ')}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final density = TileDensity.of(constraints);
          final columns = constraints.maxWidth >= 520 ? 4 : (constraints.maxWidth >= 240 ? 2 : 1);
          final rows = density.isCompact ? 1 : (constraints.maxHeight >= 220 ? 2 : 1);
          final visible = metrics.take(columns * rows).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TileHeader(
                icon: Icons.route_rounded,
                label: 'Trip',
                trailing: density.isCompact
                    ? null
                    : SizedBox.square(
                        dimension: 40,
                        child: IconButton(
                          tooltip: 'Reset trip',
                          padding: EdgeInsets.zero,
                          iconSize: 20,
                          icon: const Icon(Icons.restart_alt_rounded),
                          onPressed: telemetry.resetTrip,
                        ),
                      ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: Column(
                  children: [
                    for (var r = 0; r < rows; r++)
                      Expanded(
                        child: Row(
                          children: [
                            for (final (label, value) in visible.skip(r * columns).take(columns))
                              Expanded(
                                child: _Metric(label: label, value: value),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(
        child: FittedValue(
          value,
          style: context.textStyles.headlineMedium?.copyWith(fontWeight: FontWeight.w400),
        ),
      ),
      TileCaption(label),
    ],
  );
}
