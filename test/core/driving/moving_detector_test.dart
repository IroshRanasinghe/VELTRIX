import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/driving/moving_detector.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 20);
  Duration s(int n) => Duration(seconds: n);

  test('starts moving above 8 km/h', () {
    expect(MovingDetector().update(9, t0), isTrue);
  });

  test('stays parked at 7 km/h', () {
    expect(MovingDetector().update(7, t0), isFalse);
  });

  test('stop-and-go below the hold time stays moving', () {
    final d = MovingDetector()..update(20, t0);
    d.update(2, t0.add(s(1)));
    expect(d.update(6, t0.add(s(4))), isTrue);
    expect(d.update(2, t0.add(s(5))), isTrue);
  });

  test('stops after 5 s below 3 km/h', () {
    final d = MovingDetector()
      ..update(20, t0)
      ..update(1, t0.add(s(1)));
    expect(d.update(1, t0.add(s(6))), isFalse);
  });

  test('creeping at 5 km/h while moving keeps the lock', () {
    final d = MovingDetector()..update(20, t0);
    expect(d.update(5, t0.add(s(60))), isTrue);
  });

  test('no speed source never locks', () {
    final d = MovingDetector()..update(20, t0);
    expect(d.update(null, t0), isFalse);
  });
}
