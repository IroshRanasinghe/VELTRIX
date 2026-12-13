import 'package:equatable/equatable.dart';

/// One satellite the GNSS receiver hears (Android `GnssStatus`).
final class SatelliteSignal extends Equatable {
  const SatelliteSignal({
    required this.svid,
    required this.constellation,
    required this.cn0,
    required this.usedInFix,
  });

  /// Satellite id within its [constellation].
  final int svid;

  /// `gps`, `glonass`, `galileo`, `beidou`, `qzss`, `sbas`, `irnss` or
  /// `unknown`.
  final String constellation;

  /// Carrier-to-noise density in dB-Hz: the signal strength.
  final double cn0;

  /// Whether the receiver used it for the current position.
  final bool usedInFix;

  @override
  List<Object?> get props => [svid, constellation, cn0, usedInFix];
}
