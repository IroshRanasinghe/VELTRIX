import 'package:equatable/equatable.dart';

enum WeatherCondition {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  drizzle,
  rain,
  freezingRain,
  snow,
  thunderstorm,
  unknown;

  /// Maps a WMO weather interpretation code (used by Open-Meteo and most
  /// meteorological services).
  static WeatherCondition fromWmoCode(int code) => switch (code) {
    0 => clear,
    1 || 2 => partlyCloudy,
    3 => cloudy,
    45 || 48 => fog,
    51 || 53 || 55 => drizzle,
    56 || 57 || 66 || 67 => freezingRain,
    61 || 63 || 65 || 80 || 81 || 82 => rain,
    71 || 73 || 75 || 77 || 85 || 86 => snow,
    95 || 96 || 99 => thunderstorm,
    _ => unknown,
  };
}

/// Current conditions. Always metric; presentation converts to the user's
/// unit system.
final class WeatherReport extends Equatable {
  const WeatherReport({
    required this.temperatureC,
    required this.condition,
    required this.isDay,
    required this.fetchedAt,
    this.apparentTemperatureC,
    this.highC,
    this.lowC,
    this.humidityPercent,
    this.windSpeedKmh,
  });

  final double temperatureC;
  final WeatherCondition condition;
  final bool isDay;
  final DateTime fetchedAt;
  final double? apparentTemperatureC;
  final double? highC;
  final double? lowC;
  final int? humidityPercent;
  final double? windSpeedKmh;

  @override
  List<Object?> get props => [
    temperatureC,
    condition,
    isDay,
    fetchedAt,
    apparentTemperatureC,
    highC,
    lowC,
    humidityPercent,
    windSpeedKmh,
  ];
}
