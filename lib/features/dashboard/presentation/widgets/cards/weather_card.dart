import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../../domain/entities/weather_report.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../bloc/weather_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../dashboard_panel.dart';

class WeatherCard extends StatelessWidget {
  const WeatherCard({required this.units, super.key});

  final UnitSystem units;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WeatherCubit>().state;
    final report = state.report;
    return DashboardPanel(
      onTap: switch (state.status) {
        WeatherStatus.failed => context.read<WeatherCubit>().refresh,
        WeatherStatus.locationUnavailable => context.read<TelemetryCubit>().resolve,
        _ => null,
      },
      semanticLabel: report == null
          ? 'Weather'
          : 'Weather ${DashboardFormat.temperature(report.temperatureC, units)}, '
                '${_conditionLabel(report.condition)}',
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedSwitcher(
          duration: AppDurations.medium,
          child: report == null
              ? _Placeholder(key: ValueKey(state.status), status: state.status)
              : _Report(
                  key: const ValueKey('report'),
                  report: report,
                  units: units,
                  density: TileDensity.of(constraints),
                  wide:
                      constraints.maxWidth > constraints.maxHeight * 1.5 &&
                      constraints.maxWidth >= 260,
                ),
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.status, super.key});

  final WeatherStatus status;

  @override
  Widget build(BuildContext context) {
    final message = switch (status) {
      WeatherStatus.locationUnavailable => 'Needs location · tap',
      WeatherStatus.failed => 'Unavailable · tap to retry',
      _ => 'Checking weather…',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TileHeader(icon: Icons.wb_sunny_rounded, label: 'Weather'),
        Expanded(
          child: Align(
            alignment: Alignment.bottomLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    status == WeatherStatus.failed ? Icons.cloud_off_rounded : Icons.cloud_rounded,
                    size: 32,
                    color: context.colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(message, style: context.textStyles.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  const _Report({
    required this.report,
    required this.units,
    required this.density,
    required this.wide,
    super.key,
  });

  final WeatherReport report;
  final UnitSystem units;
  final TileDensity density;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final (icon, color) = _iconFor(report, context);
    final temperature = FittedValue(
      DashboardFormat.temperature(report.temperatureC, units),
      style: text.displayLarge?.copyWith(fontSize: 120, fontWeight: FontWeight.w200, height: 1),
    );
    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _conditionLabel(report.condition),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleMedium,
        ),
        if (report.highC != null && report.lowC != null)
          TileCaption(
            'H ${DashboardFormat.temperature(report.highC!, units)}  '
            'L ${DashboardFormat.temperature(report.lowC!, units)}',
          ),
      ],
    );

    if (density.isCompact) {
      if (wide) {
        return Row(
          children: [
            Icon(icon, color: color, size: 36),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: temperature),
            const SizedBox(width: AppSpacing.sm),
            Flexible(child: summary),
          ],
        );
      }
      // Condition spans the full width below, so it is not truncated.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Row(
              children: [
                Icon(icon, color: color, size: 32),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: temperature),
              ],
            ),
          ),
          TileCaption(_conditionLabel(report.condition)),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: density.isRoomy ? 44 : 32),
            const Spacer(),
            if (wide || density.isRoomy) Flexible(flex: 3, child: summary),
          ],
        ),
        Expanded(child: temperature),
        if (!wide && !density.isRoomy) summary,
        if (density.isRoomy) ...[
          const SizedBox(height: AppSpacing.sm),
          _Details(report: report, units: units),
        ],
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.report, required this.units});

  final WeatherReport report;
  final UnitSystem units;

  @override
  Widget build(BuildContext context) {
    final items = [
      if (report.apparentTemperatureC != null)
        (
          Icons.thermostat_rounded,
          'Feels ${DashboardFormat.temperature(report.apparentTemperatureC!, units)}',
        ),
      if (report.humidityPercent != null) (Icons.water_drop_rounded, '${report.humidityPercent}%'),
      if (report.windSpeedKmh != null)
        (Icons.air_rounded, DashboardFormat.wind(report.windSpeedKmh!, units)),
    ];
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        for (final (icon, label) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: context.colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.xs),
              Text(label, style: context.textStyles.bodySmall),
            ],
          ),
      ],
    );
  }
}

String _conditionLabel(WeatherCondition condition) => switch (condition) {
  WeatherCondition.clear => 'Clear',
  WeatherCondition.partlyCloudy => 'Partly cloudy',
  WeatherCondition.cloudy => 'Cloudy',
  WeatherCondition.fog => 'Fog',
  WeatherCondition.drizzle => 'Drizzle',
  WeatherCondition.rain => 'Rain',
  WeatherCondition.freezingRain => 'Freezing rain',
  WeatherCondition.snow => 'Snow',
  WeatherCondition.thunderstorm => 'Thunderstorm',
  WeatherCondition.unknown => '—',
};

(IconData, Color) _iconFor(WeatherReport report, BuildContext context) {
  final semantic = context.semanticColors;
  return switch (report.condition) {
    WeatherCondition.clear when report.isDay => (Icons.wb_sunny_rounded, semantic.warning),
    WeatherCondition.clear => (Icons.nightlight_round, semantic.info),
    WeatherCondition.partlyCloudy when report.isDay => (Icons.wb_cloudy_rounded, semantic.warning),
    WeatherCondition.partlyCloudy => (Icons.nights_stay_rounded, semantic.info),
    WeatherCondition.cloudy => (Icons.cloud_rounded, context.colors.onSurfaceVariant),
    WeatherCondition.fog => (Icons.foggy, context.colors.onSurfaceVariant),
    WeatherCondition.drizzle => (Icons.grain_rounded, semantic.info),
    WeatherCondition.rain => (Icons.water_drop_rounded, semantic.info),
    WeatherCondition.freezingRain => (Icons.ac_unit_rounded, semantic.info),
    WeatherCondition.snow => (Icons.ac_unit_rounded, context.colors.onSurface),
    WeatherCondition.thunderstorm => (Icons.thunderstorm_rounded, semantic.warning),
    WeatherCondition.unknown => (Icons.cloud_rounded, context.colors.onSurfaceVariant),
  };
}
