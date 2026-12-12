import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../domain/entities/power_status.dart';
import '../../bloc/power_cubit.dart';
import '../dashboard_panel.dart';

/// Vehicle battery voltage when a vehicle data link exists; otherwise the
/// device battery, labelled as such so it is never mistaken for the car's.
class BatteryCard extends StatelessWidget {
  const BatteryCard({this.onOpenVehicle, super.key});

  final VoidCallback? onOpenVehicle;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PowerCubit>().state;
    final semantic = context.semanticColors;
    final colors = context.colors;

    final String value;
    final String caption;
    final IconData icon;
    final Color color;
    final double? fill;
    if (state.vehicleVoltage case final volts?) {
      final health = VoltageHealth.of(volts);
      value = '${volts.toStringAsFixed(1)} V';
      (caption, color) = switch (health) {
        VoltageHealth.charging => ('Charging', semantic.success),
        VoltageHealth.good => ('Vehicle battery good', semantic.success),
        VoltageHealth.low => ('Vehicle battery low', semantic.warning),
        VoltageHealth.critical => ('Vehicle battery critical', semantic.danger),
      };
      icon = Icons.car_repair_rounded;
      fill = ((volts - 11.5) / 3).clamp(0.0, 1.0); // 11.5 V – 14.5 V
    } else if (state.device case final device?) {
      value = '${device.levelPercent}%';
      caption = device.charging ? 'Device charging' : 'Device battery';
      icon = device.charging
          ? Icons.battery_charging_full_rounded
          : _levelIcon(device.levelPercent);
      color = device.levelPercent <= 15
          ? semantic.danger
          : device.levelPercent <= 30
          ? semantic.warning
          : semantic.success;
      fill = device.levelPercent / 100;
    } else {
      value = state.deviceChecked ? '—' : '…';
      caption = 'No battery data';
      icon = Icons.battery_unknown_rounded;
      color = colors.onSurfaceVariant;
      fill = null;
    }

    return DashboardPanel(
      onTap: onOpenVehicle,
      semanticLabel: 'Battery $value, $caption',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth > constraints.maxHeight * 1.6 && constraints.maxWidth >= 220;
          final reading = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FittedValue(
                  value,
                  style: context.textStyles.displayMedium?.copyWith(
                    fontSize: 96,
                    fontWeight: FontWeight.w300,
                    height: 1,
                  ),
                ),
              ),
              TileCaption(caption),
              if (fill != null) ...[
                const SizedBox(height: AppSpacing.xs + AppSpacing.xxs),
                ClipRRect(
                  borderRadius: AppRadius.pillAll,
                  child: LinearProgressIndicator(
                    value: fill,
                    minHeight: 5,
                    color: color,
                    backgroundColor: colors.onSurface.withValues(alpha: 0.08),
                  ),
                ),
              ],
            ],
          );
          return Row(
            children: [
              if (wide) ...[
                Icon(icon, color: color, size: 40),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: wide
                    ? reading
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (constraints.maxHeight >= 132) ...[
                            Icon(icon, color: color, size: 24),
                            const SizedBox(height: AppSpacing.xs),
                          ],
                          Expanded(child: reading),
                        ],
                      ),
              ),
              if (wide && state.vehicleVoltage == null && constraints.maxWidth >= 360) ...[
                const SizedBox(width: AppSpacing.md),
                const Flexible(
                  child: TileCaption('Vehicle voltage: connect OBD2', textAlign: TextAlign.end),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static IconData _levelIcon(int level) => switch (level) {
    >= 95 => Icons.battery_full_rounded,
    >= 80 => Icons.battery_6_bar_rounded,
    >= 65 => Icons.battery_5_bar_rounded,
    >= 50 => Icons.battery_4_bar_rounded,
    >= 35 => Icons.battery_3_bar_rounded,
    >= 20 => Icons.battery_2_bar_rounded,
    >= 8 => Icons.battery_1_bar_rounded,
    _ => Icons.battery_0_bar_rounded,
  };
}
