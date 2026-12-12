import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/domain/repositories/location_repository.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/domain/services/solar_calculator.dart';
import 'package:veltrix/features/settings/domain/services/vehicle_accent.dart';
import 'package:veltrix/features/settings/presentation/bloc/day_night_cubit.dart';
import 'package:veltrix/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/dashboard_fakes.dart';
import '../../helpers/mocks.dart';

const _android = PlatformCapabilities(platform: TargetPlatform.android);

void main() {
  setUpAll(registerTestFallbacks);

  group('solar calculator', () {
    test('London midsummer sunrise and sunset', () {
      final e =
          sunEventsFor(latitude: 51.5074, longitude: -0.1278, dateUtc: DateTime.utc(2026, 6, 21))
              as SunCycle;
      expect(
        e.sunriseUtc.difference(DateTime.utc(2026, 6, 21, 3, 43)).inMinutes.abs(),
        lessThanOrEqualTo(5),
      );
      expect(
        e.sunsetUtc.difference(DateTime.utc(2026, 6, 21, 20, 21)).inMinutes.abs(),
        lessThanOrEqualTo(5),
      );
      expect(e.isDaylightAt(DateTime.utc(2026, 6, 21, 12)), isTrue);
      expect(e.isDaylightAt(DateTime.utc(2026, 6, 21, 23)), isFalse);
    });

    test('polar night is always night', () {
      final e = sunEventsFor(
        latitude: 69.65,
        longitude: 18.96,
        dateUtc: DateTime.utc(2026, 12, 12),
      );
      expect(e, isA<PolarNight>());
      expect(e.isDaylightAt(DateTime.utc(2026, 12, 12, 12)), isFalse);
    });

    test('polar day is always day', () {
      final e = sunEventsFor(latitude: 69.65, longitude: 18.96, dateUtc: DateTime.utc(2026, 6, 21));
      expect(e, isA<PolarDay>());
      expect(e.isDaylightAt(DateTime.utc(2026, 6, 21)), isTrue);
    });

    test('a western longitude keeps sunset after sunrise across UTC midnight', () {
      // Los Angeles: sunset is after 00:00 UTC.
      final e =
          sunEventsFor(latitude: 34.05, longitude: -118.24, dateUtc: DateTime.utc(2026, 6, 21))
              as SunCycle;
      expect(e.sunsetUtc.isAfter(e.sunriseUtc), isTrue);
      expect(
        daylightAt(latitude: 34.05, longitude: -118.24, utc: DateTime.utc(2026, 6, 22, 1)).isDay,
        isTrue,
      ); // 18:00 local
      expect(
        daylightAt(latitude: 34.05, longitude: -118.24, utc: DateTime.utc(2026, 6, 22, 6)).isDay,
        isFalse,
      ); // 23:00 local
    });

    test(
      'daylightAt never crashes across a polar year and gives no next change in polar night',
      () {
        for (var day = 0; day < 366; day++) {
          final utc = DateTime.utc(2026).add(Duration(days: day, hours: 12));
          expect(() => daylightAt(latitude: 78.22, longitude: 15.65, utc: utc), returnsNormally);
        }
        final polar = daylightAt(
          latitude: 69.65,
          longitude: 18.96,
          utc: DateTime.utc(2026, 12, 12, 12),
        );
        expect(polar.isDay, isFalse);
        expect(polar.nextChange, isNull);
      },
    );
  });

  group('vehicle accent', () {
    test('grey paint falls back to Ion', () => expect(vehicleAccentArgb(0xFF80858C), isNull));
    test('red paint becomes the accent', () => expect(vehicleAccentArgb(0xFFC8151E), 0xFFC8151E));
    test('white and black paints fall back', () {
      expect(vehicleAccentArgb(0xFFF4F6F8), isNull);
      expect(vehicleAccentArgb(0xFF101114), isNull);
    });
  });

  group('DayNightCubit', () {
    late ThemeCubit theme;
    late FakeLocationRepository location;

    setUp(() {
      // Stored preferences (the defaults: Auto) have loaded.
      theme = ThemeCubit(MockSettingsRepository())..apply(const ThemePreferences());
      location = FakeLocationRepository();
    });

    tearDown(() async {
      await theme.close();
      await location.dispose();
    });

    blocTest<DayNightCubit, DayNightState>(
      'auto with no fix uses 6–18 clock fallback',
      build: () => DayNightCubit(theme, location, _android, now: () => DateTime(2026, 6, 21, 12)),
      act: (c) => c.start(),
      expect: () => [
        DayNightState(
          isDay: true,
          basis: DayNightBasis.clockFallback,
          nextChange: DateTime(2026, 6, 21, 18),
        ),
      ],
    );

    blocTest<DayNightCubit, DayNightState>(
      'clock fallback is night before 06:00',
      build: () =>
          DayNightCubit(theme, location, _android, now: () => DateTime(2026, 6, 21, 5, 59)),
      act: (c) => c.start(),
      verify: (c) {
        expect(c.state.isDay, isFalse);
        expect(c.state.nextChange, DateTime(2026, 6, 21, 6));
      },
    );

    // 12:00 UTC: the clock alone says day, but in Los Angeles the sun has
    // not risen yet (sunrise is about 12:42 UTC), so these tests can tell a
    // sun decision from the clock fallback.
    final beforeLaSunrise = DateTime.utc(2026, 6, 21, 12);
    LocationFix laFix() => fixAt(beforeLaSunrise, latitude: 34.05, longitude: -118.24);

    test('keeps last sun-based brightness when the fix is lost', () {
      fakeAsync((async) {
        final cubit = DayNightCubit(theme, location, _android, now: () => beforeLaSunrise)..start();
        async.flushMicrotasks();
        location.emit(laFix());
        async.flushMicrotasks();
        expect(cubit.state.isDay, isFalse);
        expect(cubit.state.basis, DayNightBasis.sun);

        location.fail(Exception('GPS lost'));
        async
          ..flushMicrotasks()
          // Ticks re-decide; without a fix they must not fall back to the clock.
          ..elapse(const Duration(minutes: 3));
        expect(cubit.state.isDay, isFalse);
        expect(cubit.state.basis, DayNightBasis.sun);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    blocTest<DayNightCubit, DayNightState>(
      'a fix decides by the sun even when the clock says otherwise',
      build: () => DayNightCubit(theme, location, _android, now: () => beforeLaSunrise),
      act: (c) async {
        await c.start();
        location.emit(laFix());
      },
      expect: () => [
        isA<DayNightState>().having((s) => s.basis, 'basis', DayNightBasis.clockFallback),
        isA<DayNightState>()
            .having((s) => s.isDay, 'isDay', isFalse)
            .having((s) => s.basis, 'basis', DayNightBasis.sun)
            .having(
              (s) => s.nextChange!.difference(DateTime.utc(2026, 6, 21, 12, 42)).inMinutes.abs(),
              'minutes from expected sunrise',
              lessThanOrEqualTo(5),
            ),
      ],
    );

    test('the minute tick re-checks location access granted later', () {
      fakeAsync((async) {
        location.current = LocationAvailability.denied;
        final cubit = DayNightCubit(theme, location, _android, now: () => beforeLaSunrise)..start();
        async.flushMicrotasks();
        location.current = LocationAvailability.available;
        async.elapse(const Duration(minutes: 1));
        location.emit(laFix());
        async.flushMicrotasks();
        expect(cubit.state.basis, DayNightBasis.sun);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    blocTest<DayNightCubit, DayNightState>(
      'follow car falls back to sun and says why',
      build: () {
        theme.apply(const ThemePreferences(dayNight: DayNightMode.followCar));
        return DayNightCubit(theme, location, _android, now: () => DateTime.utc(2026, 6, 21, 12));
      },
      act: (c) async {
        await c.start();
        location.emit(fixAt(DateTime.utc(2026, 6, 21, 12), latitude: 51.5074, longitude: -0.1278));
      },
      verify: (c) {
        expect(c.state.isDay, isTrue);
        expect(c.state.basis, DayNightBasis.sun);
        expect(c.state.carSignalUnavailable, isTrue);
      },
    );

    blocTest<DayNightCubit, DayNightState>(
      'follow car with no fix says it uses the clock, not the sun',
      build: () {
        theme.apply(const ThemePreferences(dayNight: DayNightMode.followCar));
        location.current = LocationAvailability.unsupported;
        return DayNightCubit(theme, location, _android, now: () => DateTime(2026, 6, 21, 12));
      },
      act: (c) => c.start(),
      expect: () => [
        DayNightState(
          isDay: true,
          basis: DayNightBasis.clockFallback,
          nextChange: DateTime(2026, 6, 21, 18),
          carSignalUnavailable: true,
        ),
      ],
    );

    test('stays night until stored preferences load, then decides', () async {
      final unloaded = ThemeCubit(MockSettingsRepository());
      addTearDown(unloaded.close);
      // Noon: the default (Auto) would say day, but the stored choice is
      // Always night.
      final cubit = DayNightCubit(
        unloaded,
        location,
        _android,
        now: () => DateTime(2026, 6, 21, 12),
      );
      addTearDown(cubit.close);
      final states = <DayNightState>[];
      final sub = cubit.stream.listen(states.add);
      addTearDown(sub.cancel);

      await cubit.start();
      await pumpEventQueue();
      expect(cubit.state, const DayNightState(isDay: false, basis: DayNightBasis.pending));
      expect(states, isEmpty);

      unloaded.apply(const ThemePreferences(dayNight: DayNightMode.alwaysNight));
      await pumpEventQueue();
      expect(states, [const DayNightState(isDay: false, basis: DayNightBasis.fixed)]);
    });

    test('an availability check that throws does not stop later checks', () {
      fakeAsync((async) {
        final scripted = _ScriptedLocation()..availabilityThrows = true;
        final cubit = DayNightCubit(theme, scripted, _android, now: () => beforeLaSunrise)..start();
        async.flushMicrotasks();
        expect(cubit.state.basis, DayNightBasis.clockFallback);

        scripted.availabilityThrows = false;
        async.elapse(const Duration(minutes: 1));
        scripted.emit(laFix());
        async.flushMicrotasks();
        expect(cubit.state.basis, DayNightBasis.sun);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('a fix stream that ends is listened to again on the next tick', () {
      fakeAsync((async) {
        final scripted = _ScriptedLocation();
        final cubit = DayNightCubit(theme, scripted, _android, now: () => beforeLaSunrise)..start();
        async.flushMicrotasks();
        expect(scripted.listens, 1);

        scripted.end();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(minutes: 1));
        expect(scripted.listens, 2);
        scripted.emit(laFix());
        async.flushMicrotasks();
        expect(cubit.state.basis, DayNightBasis.sun);
        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    blocTest<DayNightCubit, DayNightState>(
      'always day and always night are fixed and follow preference changes',
      build: () => DayNightCubit(theme, location, _android, now: () => DateTime(2026, 6, 21, 12)),
      act: (c) async {
        await c.start();
        theme.apply(const ThemePreferences(dayNight: DayNightMode.alwaysNight));
        await Future<void>.delayed(Duration.zero);
        theme.apply(const ThemePreferences(dayNight: DayNightMode.alwaysDay));
      },
      expect: () => [
        DayNightState(
          isDay: true,
          basis: DayNightBasis.clockFallback,
          nextChange: DateTime(2026, 6, 21, 18),
        ),
        const DayNightState(isDay: false, basis: DayNightBasis.fixed),
        const DayNightState(isDay: true, basis: DayNightBasis.fixed),
      ],
    );

    blocTest<DayNightCubit, DayNightState>(
      'without location access it uses the clock and does not listen',
      build: () {
        location.current = LocationAvailability.denied;
        return DayNightCubit(theme, location, _android, now: () => DateTime(2026, 6, 21, 20));
      },
      act: (c) => c.start(),
      verify: (c) {
        expect(c.state.isDay, isFalse);
        expect(c.state.basis, DayNightBasis.clockFallback);
        expect(location.requestCount, 0);
      },
    );
  });
}

/// A location source whose stream can end and whose availability check can
/// throw. Each [watch] is a fresh stream, as a re-subscription would be.
class _ScriptedLocation implements LocationRepository {
  bool availabilityThrows = false;
  int listens = 0;
  StreamController<LocationFix>? _current;

  void emit(LocationFix fix) => _current?.add(fix);
  void end() => unawaited(_current?.close());

  @override
  Future<LocationAvailability> availability({bool request = false}) async {
    if (availabilityThrows) throw StateError('provider crashed');
    return LocationAvailability.available;
  }

  @override
  Stream<LocationFix> watch() {
    listens++;
    return (_current = StreamController<LocationFix>()).stream;
  }

  @override
  Future<bool> openSettings(LocationAvailability availability) async => false;
}
