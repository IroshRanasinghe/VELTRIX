import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../app/theme/app_typography.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../formatting/dashboard_format.dart';

/// The GPS speed in the short-screen top strip's centre (mockup 25's
/// greeting and clock strip), where Atlas on short screens puts it (its
/// content has no room for a speed card). Without a fix it is a muted dash, never a number. Tapping
/// opens driving mode, as the Hero speed does.
class StatusBarSpeed extends StatelessWidget {
  const StatusBarSpeed({required this.units, required this.onTap, super.key});

  final UnitSystem units;
  final VoidCallback onTap;

  /// Larger than the strip's 22 px clock: the speed is the value a driver
  /// glances for. Fits the 56 dp strip.
  static const double numeralSize = 32;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mps = context.select(
      (TelemetryCubit c) => c.state.isAvailable && c.state.fix != null ? c.state.speedMps : null,
    );
    final speed = mps == null ? null : DashboardFormat.speed(mps, units).round();
    final unit = DashboardFormat.speedUnit(units);
    return Semantics(
      button: true,
      label: '${speed == null ? 'Speed unavailable' : 'Speed $speed $unit'}. Open driving mode',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Center(
              widthFactor: 1,
              // Only the figures scale down; the target keeps its size.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      speed?.toString() ?? '—',
                      maxLines: 1,
                      style: AppTypography.numeral(
                        fontSize: numeralSize,
                        fontWeight: FontWeight.w600,
                        color: speed == null
                            ? colors.onSurfaceVariant.withValues(alpha: 0.6)
                            : colors.onSurface,
                      ).copyWith(height: 1),
                    ),
                    const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
                    Text(
                      unit,
                      maxLines: 1,
                      style: context.textStyles.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        letterSpacing: 1,
                      ),
                    ),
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
