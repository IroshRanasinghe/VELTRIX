import '../../../settings/domain/entities/app_settings.dart';

/// Unit conversion and text formatting for dashboard readouts.
abstract final class DashboardFormat {
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String _two(int value) => value.toString().padLeft(2, '0');

  /// `14:05` or `2:05`; [seconds] appends `:09`.
  static String time(DateTime t, {required bool use24Hour, bool seconds = false}) {
    final hour = use24Hour ? _two(t.hour) : '${t.hour % 12 == 0 ? 12 : t.hour % 12}';
    return '$hour:${_two(t.minute)}${seconds ? ':${_two(t.second)}' : ''}';
  }

  static String dayPeriod(DateTime t) => t.hour < 12 ? 'AM' : 'PM';

  /// `Saturday, 12 December`, or `Sat 12 Dec` when [short].
  static String date(DateTime t, {bool short = false}) {
    final weekday = _weekdays[t.weekday - 1];
    final month = _months[t.month - 1];
    return short
        ? '${weekday.substring(0, 3)} ${t.day} ${month.substring(0, 3)}'
        : '$weekday, ${t.day} $month';
  }

  static double speed(double metersPerSecond, UnitSystem units) =>
      metersPerSecond * (units == UnitSystem.metric ? 3.6 : 2.236936);

  static String speedUnit(UnitSystem units) => units == UnitSystem.metric ? 'km/h' : 'mph';

  /// Full-scale value of the speedometer arc.
  static double speedScale(UnitSystem units) => units == UnitSystem.metric ? 220 : 140;

  static String distance(double meters, UnitSystem units) {
    final value = units == UnitSystem.metric ? meters / 1000 : meters / 1609.344;
    final unit = units == UnitSystem.metric ? 'km' : 'mi';
    // One decimal below 100; whole numbers above (99.96 rounds to "100").
    return '${value < 99.95 ? value.toStringAsFixed(1) : value.round()} $unit';
  }

  static String temperature(double celsius, UnitSystem units) {
    final value = units == UnitSystem.metric ? celsius : celsius * 9 / 5 + 32;
    return '${value.round()}°';
  }

  static String wind(double kmh, UnitSystem units) =>
      units == UnitSystem.metric ? '${kmh.round()} km/h' : '${(kmh / 1.609344).round()} mph';

  /// `1:05` (h:mm) for a trip duration, `12 min` under an hour.
  static String duration(Duration d) =>
      d.inHours > 0 ? '${d.inHours}:${_two(d.inMinutes % 60)}' : '${d.inMinutes} min';

  /// Trip driving time: `—` until the trip has moved, then [duration], or
  /// `0:42` (h:mm, mockup 04) with [hoursMinutes].
  static String tripTime(Duration d, {bool hoursMinutes = false}) {
    if (d == Duration.zero) return '—';
    return hoursMinutes ? '${d.inHours}:${_two(d.inMinutes % 60)}' : duration(d);
  }

  static const _cardinals = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];

  static String cardinal(double degrees) => _cardinals[((degrees % 360) / 45).round() % 8];

  static String heading(double degrees) => '${(degrees % 360).round().toString().padLeft(3, '0')}°';
}
