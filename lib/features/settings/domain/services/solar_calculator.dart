import 'dart:math' as math;

/// Sunrise and sunset for one place and day, from the NOAA sunrise equation.
sealed class SunEvents {
  const SunEvents();

  bool isDaylightAt(DateTime utc);
}

/// A normal day: the sun rises and sets. [sunsetUtc] is always after
/// [sunriseUtc], even when sunset falls after midnight UTC.
final class SunCycle extends SunEvents {
  const SunCycle(this.sunriseUtc, this.sunsetUtc);

  final DateTime sunriseUtc;
  final DateTime sunsetUtc;

  @override
  bool isDaylightAt(DateTime utc) => !utc.isBefore(sunriseUtc) && utc.isBefore(sunsetUtc);
}

/// The sun stays above the horizon all day.
final class PolarDay extends SunEvents {
  const PolarDay();

  @override
  bool isDaylightAt(DateTime utc) => true;
}

/// The sun stays below the horizon all day.
final class PolarNight extends SunEvents {
  const PolarNight();

  @override
  bool isDaylightAt(DateTime utc) => false;
}

/// Official zenith: the sun's centre 50′ below the horizon (refraction plus
/// the solar disc's radius).
const double _zenith = 90.833;

/// Sun events for the UTC calendar day of [dateUtc] at a place.
SunEvents sunEventsFor({
  required double latitude,
  required double longitude,
  required DateTime dateUtc,
}) {
  final day = DateTime.utc(dateUtc.year, dateUtc.month, dateUtc.day);
  final dayOfYear = day.difference(DateTime.utc(day.year)).inDays + 1;
  final rise = _eventHourUtc(latitude, longitude, dayOfYear, rising: true);
  final set = _eventHourUtc(latitude, longitude, dayOfYear, rising: false);
  if (rise is _Polar) return rise.day ? const PolarDay() : const PolarNight();
  if (set is _Polar) return set.day ? const PolarDay() : const PolarNight();
  final sunrise = day.add(_hours((rise as _Hour).value));
  var sunset = day.add(_hours((set as _Hour).value));
  if (!sunset.isAfter(sunrise)) sunset = sunset.add(const Duration(days: 1));
  return SunCycle(sunrise, sunset);
}

/// Whether it is daylight at [utc] at a place, and when that next changes
/// (`null` in polar day or night, when it doesn't change in the next day).
///
/// Checks the UTC days either side as well, because a place's daylight
/// interval can straddle UTC midnight.
({bool isDay, DateTime? nextChange}) daylightAt({
  required double latitude,
  required double longitude,
  required DateTime utc,
}) {
  final now = utc.toUtc();
  final events = [
    for (final offset in const [-1, 0, 1])
      sunEventsFor(
        latitude: latitude,
        longitude: longitude,
        dateUtc: now.add(Duration(days: offset)),
      ),
  ];
  final cycles = events.whereType<SunCycle>();
  final isDay = cycles.any((c) => c.isDaylightAt(now)) || events[1] is PolarDay;
  DateTime? next;
  for (final c in cycles) {
    for (final t in [c.sunriseUtc, c.sunsetUtc]) {
      if (t.isAfter(now) && (next == null || t.isBefore(next))) next = t;
    }
  }
  return (isDay: isDay, nextChange: next);
}

Duration _hours(double hours) =>
    Duration(microseconds: (hours * Duration.microsecondsPerHour).round());

sealed class _Event {}

final class _Hour extends _Event {
  _Hour(this.value);
  final double value;
}

final class _Polar extends _Event {
  _Polar({required this.day});
  final bool day;
}

double _rad(double deg) => deg * math.pi / 180;
double _deg(double rad) => rad * 180 / math.pi;
double _wrap(double value, double range) => ((value % range) + range) % range;

/// UTC hour (0–24) of sunrise or sunset, or which polar case applies.
_Event _eventHourUtc(double latitude, double longitude, int dayOfYear, {required bool rising}) {
  final lngHour = longitude / 15;
  final t = dayOfYear + ((rising ? 6 : 18) - lngHour) / 24;

  final meanAnomaly = 0.9856 * t - 3.289;
  final trueLongitude = _wrap(
    meanAnomaly +
        1.916 * math.sin(_rad(meanAnomaly)) +
        0.020 * math.sin(_rad(2 * meanAnomaly)) +
        282.634,
    360,
  );

  var rightAscension = _wrap(_deg(math.atan(0.91764 * math.tan(_rad(trueLongitude)))), 360);
  // Same quadrant as the true longitude.
  rightAscension += (trueLongitude / 90).floor() * 90 - (rightAscension / 90).floor() * 90;
  rightAscension /= 15;

  final sinDec = 0.39782 * math.sin(_rad(trueLongitude));
  final cosDec = math.cos(math.asin(sinDec));
  final cosH =
      (math.cos(_rad(_zenith)) - sinDec * math.sin(_rad(latitude))) /
      (cosDec * math.cos(_rad(latitude)));
  if (cosH > 1) return _Polar(day: false);
  if (cosH < -1) return _Polar(day: true);

  final hourAngle = (rising ? 360 - _deg(math.acos(cosH)) : _deg(math.acos(cosH))) / 15;
  final localMeanTime = hourAngle + rightAscension - 0.06571 * t - 6.622;
  return _Hour(_wrap(localMeanTime - lngHour, 24));
}
