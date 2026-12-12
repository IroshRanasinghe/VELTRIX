import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../app/theme/app_typography.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../bloc/weather_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../home_common.dart';
import '../weather_presentation.dart';

/// Greeting, date, weather summary and clock.
///
/// Regular: greeting over date on the left, weather and a large clock on
/// the right. [compact] folds everything into one line for short head
/// units and phones.
class HeroHeader extends StatelessWidget {
  const HeroHeader({
    required this.units,
    required this.use24Hour,
    required this.onToggleClock,
    this.compact = false,
    this.showWeather = true,
    super.key,
  });

  final UnitSystem units;
  final bool use24Hour;
  final VoidCallback onToggleClock;
  final bool compact;
  final bool showWeather;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        NowBuilder(builder: (context, now) => _build(context, now, constraints.maxWidth)),
  );

  Widget _build(BuildContext context, DateTime now, double width) {
    final text = context.textStyles;
    // The clock keeps its share of the width and scales down within it,
    // e.g. with large text; weather gives way first on narrow heroes.
    final clock = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width * (compact ? 0.3 : 0.45)),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: _Clock(
          now: now,
          use24Hour: use24Hour,
          onTap: onToggleClock,
          fontSize: compact ? 34 : (width >= 700 ? 56 : 44),
        ),
      ),
    );
    final weather = showWeather && width >= (compact ? 640 : 560)
        ? WeatherSummary(units: units, dense: compact)
        : null;
    if (compact) {
      return Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: greetingFor(now), style: text.titleMedium),
                  TextSpan(
                    text: '  ·  ${DashboardFormat.date(now, short: true)}',
                    style: text.bodySmall,
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          if (weather != null) ...[
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width * 0.3),
              child: weather,
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          clock,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                greetingFor(now),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                DashboardFormat.date(now),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        // Bounded rather than Flexible: a Flexible keeps its unused share of
        // the row, which would leave the clock adrift mid-panel.
        if (weather != null) ...[
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * 0.3),
            child: weather,
          ),
          const SizedBox(width: AppSpacing.lg),
        ],
        clock,
      ],
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock({
    required this.now,
    required this.use24Hour,
    required this.onTap,
    required this.fontSize,
  });

  final DateTime now;
  final bool use24Hour;
  final VoidCallback onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final time = DashboardFormat.time(now, use24Hour: use24Hour);
    final colors = context.colors;
    return Semantics(
      button: true,
      label:
          'Clock $time${use24Hour ? '' : ' ${DashboardFormat.dayPeriod(now)}'}. '
          'Tap to switch between 12 and 24 hour',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget - 8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  time,
                  style: AppTypography.numeral(fontSize: fontSize, color: colors.onSurface),
                ),
                if (!use24Hour) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    DashboardFormat.dayPeriod(now),
                    style: AppTypography.numeral(
                      fontSize: fontSize * 0.36,
                      fontWeight: FontWeight.w600,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One-line current conditions, or why there are none. Taps fix what can
/// be fixed: retry after a failure, or ask for location.
class WeatherSummary extends StatelessWidget {
  const WeatherSummary({required this.units, this.dense = false, super.key});

  final UnitSystem units;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WeatherCubit>().state;
    final report = state.report;
    final muted = context.colors.onSurfaceVariant;
    if (report == null) {
      return switch (state.status) {
        WeatherStatus.locationUnavailable => StatusChip(
          icon: Icons.location_off_rounded,
          label: 'Weather needs location',
          dense: dense,
          onTap: context.read<TelemetryCubit>().resolve,
        ),
        WeatherStatus.failed => StatusChip(
          icon: Icons.cloud_off_rounded,
          label: 'Weather offline · retry',
          dense: dense,
          onTap: context.read<WeatherCubit>().refresh,
        ),
        _ => StatusChip(icon: Icons.cloud_queue_rounded, label: 'Weather…', color: muted),
      };
    }
    final (icon, color) = weatherIcon(report, context);
    final temperature = DashboardFormat.temperature(report.temperatureC, units);
    final condition = weatherConditionLabel(report.condition);
    return Semantics(
      label: 'Weather $temperature, $condition',
      excludeSemantics: true,
      // Scales down rather than overflowing when space is tight.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: dense ? 24 : 30),
            const SizedBox(width: AppSpacing.sm),
            Text(
              temperature,
              style: AppTypography.numeral(
                fontSize: dense ? 24 : 32,
                color: context.colors.onSurface,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(condition, maxLines: 1, style: context.textStyles.bodySmall),
            const SizedBox(width: AppSpacing.xs),
            const DemoBadge(),
          ],
        ),
      ),
    );
  }
}
