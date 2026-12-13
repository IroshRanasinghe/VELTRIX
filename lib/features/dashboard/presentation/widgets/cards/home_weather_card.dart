import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/theme/app_tokens.dart';
import '../../../../../app/theme/app_typography.dart';
import '../../../../../core/errors/failures.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../settings/domain/entities/app_settings.dart';
import '../../bloc/dashboard_cubit.dart';
import '../../bloc/telemetry_cubit.dart';
import '../../bloc/weather_cubit.dart';
import '../../formatting/dashboard_format.dart';
import '../dashboard_panel.dart';
import '../home_common.dart';
import '../weather_presentation.dart';

/// The wide Home's one-line weather card, under the media panel
/// (mockup 02: "29° / 24° · Now 26° · Showers").
///
/// Offline it says so and keeps the last reading with its time ("Weather
/// paused · No internet · last update 08:10, 24°", mockup 05); tapping
/// retries. Without location it asks for it. Nothing is guessed.
class HomeWeatherCard extends StatelessWidget {
  const HomeWeatherCard({required this.units, super.key});

  final UnitSystem units;

  /// Mockup 02: a 34 px icon, the reading at 30 px and the low at 20 px.
  static const double iconSize = 34;
  static const double valueSize = 30;
  static const double lowSize = 20;

  /// Mockup 05: the two-line card is 75 px tall (12 px padding each side).
  static const double minContentHeight = 50;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WeatherCubit>().state;
    final use24Hour = context.select((DashboardCubit c) => c.state.use24HourClock);
    final report = state.report;
    final failure = state.failure;
    final colors = context.colors;

    final (
      IconData icon,
      Color iconColor,
      Widget body,
      VoidCallback? onTap,
      String semantics,
    ) = switch (state.status) {
      _ when report != null && failure == null => () {
        final (icon, color) = weatherIcon(report, context);
        final now = DashboardFormat.temperature(report.temperatureC, units);
        final condition = weatherConditionLabel(report.condition);
        final high = report.highC;
        final low = report.lowC;
        final range = high != null && low != null;
        return (
          icon,
          color,
          _Lines(
            title: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  range ? DashboardFormat.temperature(high, units) : now,
                  maxLines: 1,
                  style: AppTypography.numeral(
                    fontSize: valueSize,
                    color: colors.onSurface,
                  ).copyWith(height: 1),
                ),
                if (range) ...[
                  const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
                  Text(
                    '/ ${DashboardFormat.temperature(low, units)}',
                    maxLines: 1,
                    style: AppTypography.numeral(fontSize: lowSize, color: colors.onSurfaceVariant),
                  ),
                ],
                const SizedBox(width: AppSpacing.sm),
                const DemoBadge(),
              ],
            ),
            caption: range ? 'Now $now · $condition' : condition,
          ),
          null,
          range
              ? 'Weather: high ${DashboardFormat.temperature(high, units)}, '
                    'low ${DashboardFormat.temperature(low, units)}, now $now, $condition'
              : 'Weather $now, $condition',
        );
      }(),
      _ when report != null => () {
        final last =
            '${_time(report.fetchedAt, use24Hour: use24Hour)}, '
            '${DashboardFormat.temperature(report.temperatureC, units)}';
        final caption = '${_reason(failure)} · last update $last';
        return (
          Icons.cloud_off_rounded,
          colors.onSurfaceVariant.withValues(alpha: 0.6),
          _Lines.text(context, 'Weather paused', caption),
          context.read<WeatherCubit>().refresh,
          'Weather paused. $caption. Tap to retry',
        );
      }(),
      WeatherStatus.failed => (
        Icons.cloud_off_rounded,
        colors.onSurfaceVariant.withValues(alpha: 0.6),
        _Lines.text(context, 'Weather paused', '${_reason(failure)} · tap to retry'),
        context.read<WeatherCubit>().refresh,
        'Weather paused. ${_reason(failure)}. Tap to retry',
      ),
      WeatherStatus.locationUnavailable => (
        Icons.location_off_rounded,
        context.semanticColors.warning,
        _Lines.text(context, 'Weather needs location', 'Allow location for local weather'),
        context.read<TelemetryCubit>().resolve,
        'Weather needs location. Tap to allow location',
      ),
      WeatherStatus.loading => (
        Icons.cloud_queue_rounded,
        colors.onSurfaceVariant,
        _Lines.text(context, 'Weather', 'Checking weather…'),
        null,
        'Checking weather',
      ),
      WeatherStatus.waitingForLocation || WeatherStatus.ready => (
        Icons.cloud_queue_rounded,
        colors.onSurfaceVariant,
        _Lines.text(context, 'Weather', 'Waiting for a GPS fix'),
        null,
        'Weather waiting for a GPS fix',
      ),
    };

    return DashboardPanel(
      onTap: onTap,
      semanticLabel: semantics,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: ConstrainedBox(
        // Room for the two lines at the user's text size; a touch-sized card.
        constraints: const BoxConstraints(minHeight: minContentHeight),
        child: ExcludeSemantics(
          child: Row(
            children: [
              Icon(icon, size: iconSize, color: iconColor),
              const SizedBox(width: AppSpacing.md + AppSpacing.xxs),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }

  static String _time(DateTime t, {required bool use24Hour}) {
    final time = DashboardFormat.time(t, use24Hour: use24Hour);
    return use24Hour ? time : '$time ${DashboardFormat.dayPeriod(t)}';
  }

  /// Why the last refresh failed, in a few words.
  static String _reason(Failure? failure) => switch (failure) {
    NetworkFailure(reason: NetworkFailureReason.noConnection) => 'No internet',
    NetworkFailure(reason: NetworkFailureReason.timeout) => 'Connection timed out',
    _ => 'Weather service unavailable',
  };
}

/// A title over a muted one-line caption.
class _Lines extends StatelessWidget {
  const _Lines({required this.title, required this.caption});

  _Lines.text(BuildContext context, String title, this.caption)
    : title = Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.textStyles.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      );

  final Widget title;
  final String caption;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: title),
      Text(
        caption,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.textStyles.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
      ),
    ],
  );
}
