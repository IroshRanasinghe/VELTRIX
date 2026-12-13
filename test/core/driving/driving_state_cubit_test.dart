import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/driving/driving_state_cubit.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';

import '../../helpers/dashboard_fakes.dart';

/// The fake clock starts here.
final _start = DateTime.utc(2026);

LocationFix _fix(double? mps, {DateTime? at}) =>
    LocationFix(latitude: 6.9, longitude: 79.8, timestamp: at ?? _start, speedMps: mps);

void main() {
  test('converts m/s to km/h and locks above 8 km/h', () {
    fakeAsync((async) {
      final location = FakeLocationRepository();
      final cubit = DrivingStateCubit(location, now: async.getClock(_start).now);
      cubit.start();
      async.flushMicrotasks();
      location.emit(_fix(10));
      async.flushMicrotasks();
      expect(cubit.state.moving, isTrue);
      expect(cubit.state.speedKmh, closeTo(36, 0.001));
      expect(cubit.state.hasSpeedSource, isTrue);
      cubit.close();
    });
  });

  test('a missing or negative speed is no source and not moving', () {
    fakeAsync((async) {
      final location = FakeLocationRepository();
      final cubit = DrivingStateCubit(location, now: async.getClock(_start).now);
      cubit.start();
      async.flushMicrotasks();
      location.emit(_fix(10));
      async.flushMicrotasks();
      location.emit(_fix(-1));
      async.flushMicrotasks();
      expect(cubit.state, const DrivingState());
      cubit.close();
    });
  });

  test('location not available is no source', () {
    fakeAsync((async) {
      final location = FakeLocationRepository(current: LocationAvailability.denied);
      final cubit = DrivingStateCubit(location, now: async.getClock(_start).now);
      cubit.start();
      async.flushMicrotasks();
      expect(cubit.state, const DrivingState());
      cubit.close();
    });
  });

  test('a stream error drops the source', () {
    fakeAsync((async) {
      final location = FakeLocationRepository();
      final cubit = DrivingStateCubit(location, now: async.getClock(_start).now);
      cubit.start();
      async.flushMicrotasks();
      location.emit(_fix(10));
      async.flushMicrotasks();
      location.fail(StateError('gps lost'));
      async.flushMicrotasks();
      expect(cubit.state.moving, isFalse);
      expect(cubit.state.hasSpeedSource, isFalse);
      cubit.close();
    });
  });

  test('a stream that goes silent ends moving', () {
    fakeAsync((async) {
      final location = FakeLocationRepository();
      final cubit = DrivingStateCubit(location, now: async.getClock(_start).now);
      cubit.start();
      async.flushMicrotasks();
      location.emit(_fix(10));
      async.flushMicrotasks();
      expect(cubit.state.moving, isTrue);
      async.elapse(const Duration(seconds: 12));
      expect(cubit.state.moving, isFalse);
      expect(cubit.state.hasSpeedSource, isFalse);
      cubit.close();
    });
  });

  test('denied location is asked about again only every 10 s, not every second', () {
    fakeAsync((async) {
      final location = FakeLocationRepository(current: LocationAvailability.denied);
      final cubit = DrivingStateCubit(location, now: async.getClock(_start).now);
      cubit.start();
      async.flushMicrotasks();
      expect(location.availabilityCalls, 1);
      async.elapse(const Duration(seconds: 9));
      expect(location.availabilityCalls, 1);
      async.elapse(const Duration(seconds: 2));
      expect(location.availabilityCalls, 2);

      // Granted meanwhile: the next recheck starts listening.
      location.current = LocationAvailability.available;
      async.elapse(const Duration(seconds: 10));
      location.emit(_fix(10, at: _start.add(const Duration(seconds: 21))));
      async.flushMicrotasks();
      expect(cubit.state.moving, isTrue);
      final calls = location.availabilityCalls;
      async.elapse(const Duration(seconds: 5));
      expect(location.availabilityCalls, calls, reason: 'no checks while listening');
      cubit.close();
    });
  });

  test("speed age comes from the fix's own time, so a replayed old fix is no source", () {
    fakeAsync((async) {
      final location = FakeLocationRepository();
      final cubit = DrivingStateCubit(location, now: async.getClock(_start).now);
      cubit.start();
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 30));
      location.emit(_fix(10)); // taken 30 s ago
      async.flushMicrotasks();
      expect(cubit.state.hasSpeedSource, isFalse);
      expect(cubit.state.moving, isFalse);
      cubit.close();
    });
  });
}
