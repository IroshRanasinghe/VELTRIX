import '../../domain/entities/source_status.dart';

/// Words and labels of the Status and GPS screens (pure, unit-tested).
abstract final class StatusFormat {
  static String title(StatusSource source) => switch (source) {
    StatusSource.gps => 'GPS / Location',
    StatusSource.compass => 'Compass',
    StatusSource.bluetooth => 'Bluetooth',
    StatusSource.network => 'Wi-Fi / internet',
    StatusSource.obd => 'OBD-II',
    StatusSource.power => 'Power',
  };

  /// The pill on each card (spec §7 labels).
  static String pill(SourceState state) => switch (state) {
    SourceState.live => 'LIVE',
    SourceState.degraded => 'WAITING',
    SourceState.offline => 'OFFLINE',
    SourceState.notSetUp => 'NOT SET UP',
    SourceState.denied => 'DENIED',
    SourceState.unavailable => 'NOT AVAILABLE',
  };

  /// Header chip: "4 of 6 sources available".
  static String available(int live, int total) => '$live of $total sources available';

  /// How old a fix is, as the GPS card says it ("Fix 1 s ago").
  static String fixAge(Duration age) {
    final seconds = age.inSeconds < 0 ? 0 : age.inSeconds;
    if (seconds < 60) return '$seconds s ago';
    if (seconds < 3600) return '${seconds ~/ 60} min ago';
    return '${seconds ~/ 3600} h ago';
  }

  /// The GPS page's Last fix tile: "now" within 2 s, then "5 s", "3 min".
  static String lastFix(Duration age) {
    final seconds = age.inSeconds < 0 ? 0 : age.inSeconds;
    if (seconds <= 2) return 'now';
    if (seconds < 60) return '$seconds s';
    if (seconds < 3600) return '${seconds ~/ 60} min';
    return '${seconds ~/ 3600} h';
  }

  /// Chart label: the constellation's letter and the satellite id ("G17",
  /// "C10", "E27", "J195").
  static String satelliteLabel(String constellation, int svid) {
    final prefix = switch (constellation) {
      'gps' => 'G',
      'glonass' => 'R',
      'galileo' => 'E',
      'beidou' => 'C',
      'qzss' => 'J',
      'sbas' => 'S',
      'irnss' => 'I',
      _ => '?',
    };
    return '$prefix$svid';
  }
}
