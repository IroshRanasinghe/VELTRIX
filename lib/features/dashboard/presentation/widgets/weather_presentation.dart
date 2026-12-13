import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../domain/entities/weather_report.dart';

/// Short display name of [condition].
String weatherConditionLabel(WeatherCondition condition) => switch (condition) {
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

/// Icon and tint for [report]'s conditions (day/night aware).
(IconData, Color) weatherIcon(WeatherReport report, BuildContext context) {
  final semantic = context.semanticColors;
  return switch (report.condition) {
    WeatherCondition.clear when report.isDay => (Icons.wb_sunny_rounded, semantic.warning),
    WeatherCondition.clear => (Icons.nightlight_round, semantic.info),
    WeatherCondition.partlyCloudy when report.isDay => (Icons.wb_cloudy_rounded, semantic.warning),
    WeatherCondition.partlyCloudy => (Icons.nights_stay_rounded, semantic.info),
    WeatherCondition.cloudy => (Icons.cloud_rounded, context.colors.onSurfaceVariant),
    WeatherCondition.fog => (Icons.foggy, context.colors.onSurfaceVariant),
    WeatherCondition.drizzle => (Icons.grain_rounded, semantic.info),
    // An umbrella: Material has no plain rain glyph, `cloudy_snowing` reads
    // as snow, and the water drop already means humidity on the weather card.
    WeatherCondition.rain => (Icons.umbrella_rounded, semantic.info),
    WeatherCondition.freezingRain => (Icons.ac_unit_rounded, semantic.info),
    WeatherCondition.snow => (Icons.ac_unit_rounded, context.colors.onSurface),
    WeatherCondition.thunderstorm => (Icons.thunderstorm_rounded, semantic.warning),
    WeatherCondition.unknown => (Icons.cloud_rounded, context.colors.onSurfaceVariant),
  };
}
