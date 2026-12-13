import 'dart:collection';

/// Whether the gauge reads as steady (Ion) or accelerating (amber).
enum GaugeTone { steady, accelerating }

/// Turns consecutive real speed readings into a [GaugeTone].
///
/// It averages the acceleration over [window] (speed now against speed one
/// window ago), so a single jumpy reading never colours the gauge. Time is
/// passed in, so it reads no clock and is deterministic in tests.
class AccelerationTone {
  AccelerationTone({this.thresholdMps2 = 1.5, this.window = const Duration(seconds: 2)});

  /// Average acceleration above this reads as accelerating.
  final double thresholdMps2;

  /// How far back the average reaches. Held until a reading this old exists.
  final Duration window;

  final Queue<({double speedMps, DateTime at})> _samples = Queue();

  /// Feeds one reading and returns the tone. A `null` speed (no source)
  /// forgets the history and reads steady.
  GaugeTone update(double? speedMps, DateTime at) {
    if (speedMps == null) {
      _samples.clear();
      return GaugeTone.steady;
    }
    if (_samples.isNotEmpty && !at.isAfter(_samples.last.at)) return _tone(speedMps, at);
    _samples.addLast((speedMps: speedMps, at: at));
    // Keep exactly one reading at or before the start of the window.
    while (_samples.length > 1 && at.difference(_second.at) >= window) {
      _samples.removeFirst();
    }
    return _tone(speedMps, at);
  }

  ({double speedMps, DateTime at}) get _second => _samples.elementAt(1);

  GaugeTone _tone(double speedMps, DateTime at) {
    if (_samples.isEmpty) return GaugeTone.steady;
    final oldest = _samples.first;
    final span = at.difference(oldest.at);
    if (span < window) return GaugeTone.steady;
    final seconds = span.inMicroseconds / Duration.microsecondsPerSecond;
    final acceleration = (speedMps - oldest.speedMps) / seconds;
    return acceleration > thresholdMps2 ? GaugeTone.accelerating : GaugeTone.steady;
  }
}
