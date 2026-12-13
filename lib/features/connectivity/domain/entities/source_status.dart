import 'package:equatable/equatable.dart';

/// The six sources on the Status screen (spec §7, mockup 11), in its
/// reading order.
enum StatusSource { gps, compass, bluetooth, network, obd, power }

/// How usable a source is right now. Only [live] counts as available.
enum SourceState {
  /// Real data is arriving.
  live,

  /// Working, but without usable data yet (searching, no heading, stale).
  degraded,

  /// Switched off or disconnected (no internet, Bluetooth off, GPS off).
  offline,

  /// Needs setup that doesn't exist yet (OBD-II in phase 1).
  notSetUp,

  /// The user declined the permission the source needs.
  denied,

  /// This device or platform can't provide it.
  unavailable,
}

/// One source's honest state, with the words the Status screen shows.
final class SourceStatus extends Equatable {
  const SourceStatus({
    required this.source,
    required this.state,
    required this.headline,
    this.unit,
    this.detail,
    this.reason,
    this.numeric = false,
  });

  final StatusSource source;
  final SourceState state;

  /// The main line: a reading ("15", "NE", "82%") or a short phrase
  /// ("No internet").
  final String headline;

  /// A muted suffix after a [numeric] headline ("satellites · ± 3 m").
  final String? unit;

  /// A muted line describing the reading ("From GPS course while moving").
  final String? detail;

  /// Why the source isn't live, or what is paused because of it.
  final String? reason;

  /// Whether [headline] is a reading, drawn in the large numeral face.
  final bool numeric;

  bool get isLive => state == SourceState.live;

  @override
  List<Object?> get props => [source, state, headline, unit, detail, reason, numeric];
}
