/// Decides whether the car is moving from speed samples, with hysteresis so
/// stop-and-go traffic doesn't toggle the locks every second.
///
/// Pure: time is passed in, so it needs no timers.
class MovingDetector {
  MovingDetector({this.startKmh = 8, this.stopKmh = 3, this.stopHold = const Duration(seconds: 5)});

  /// Moving starts above this speed.
  final double startKmh;

  /// Moving may end once the speed has stayed below this...
  final double stopKmh;

  /// ...for this long without interruption.
  final Duration stopHold;

  bool _moving = false;
  DateTime? _slowSince;

  bool get isMoving => _moving;

  /// Feeds one sample and returns [isMoving]. A `null` speed means there is
  /// no speed source, which forces not moving.
  bool update(double? speedKmh, DateTime at) {
    if (speedKmh == null) {
      _moving = false;
      _slowSince = null;
      return false;
    }
    if (!_moving) {
      if (speedKmh > startKmh) _moving = true;
      _slowSince = null;
      return _moving;
    }
    if (speedKmh >= stopKmh) {
      _slowSince = null;
    } else {
      final since = _slowSince ??= at;
      if (at.difference(since) >= stopHold) {
        _moving = false;
        _slowSince = null;
      }
    }
    return _moving;
  }
}
