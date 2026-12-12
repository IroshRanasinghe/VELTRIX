import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/dashboard/data/repositories/geolocator_location_repository.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/domain/entities/trip_summary.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart';

import '../../helpers/dashboard_fakes.dart';
import '../../helpers/mocks.dart';

final t0 = DateTime(2026, 12, 12, 8);

/// About 0.0001° of latitude ≈ 11.1 m.
const double degPer10m = 10 / 111195;

void main() {
  group('haversine', () {
    test('one degree of latitude is about 111 km', () {
      expect(haversineMeters(0, 0, 1, 0), closeTo(111195, 10));
    });
  });

  group('TripComputer', () {
    test('accumulates distance, moving time and top speed while moving', () {
      final trip = TripComputer();
      for (var i = 0; i <= 10; i++) {
        trip.add(
          fixAt(
            t0.add(Duration(seconds: i)),
            latitude: i * degPer10m,
            speedMps: 10 + i.toDouble(),
          ),
        );
      }
      expect(trip.summary.distanceMeters, closeTo(100, 0.5));
      expect(trip.summary.movingTime, const Duration(seconds: 10));
      expect(trip.summary.maxSpeedMps, 20);
      expect(trip.summary.averageSpeedMps, closeTo(10, 0.1));
    });

    test('ignores jitter while parked', () {
      final trip = TripComputer()
        ..add(fixAt(t0, speedMps: 0))
        ..add(fixAt(t0.add(const Duration(seconds: 1)), latitude: 6.92712, speedMps: 0.2));
      expect(trip.summary, const TripSummary());
    });

    test('ignores inaccurate fixes and teleport jumps', () {
      final trip = TripComputer()
        ..add(fixAt(t0, speedMps: 10))
        ..add(fixAt(t0.add(const Duration(seconds: 1)), latitude: 7, speedMps: 10)) // ~8 km
        ..add(
          fixAt(t0.add(const Duration(seconds: 2)), latitude: 6.9272, speedMps: 10, accuracy: 200),
        );
      expect(trip.summary.distanceMeters, 0);
    });

    test('long gaps add no moving time', () {
      final trip = TripComputer()
        ..add(fixAt(t0, speedMps: 10))
        ..add(fixAt(t0.add(const Duration(minutes: 5)), latitude: 6.93, speedMps: 10));
      expect(trip.summary.movingTime, Duration.zero);
    });

    test('derives speed from positions when the platform reports none', () {
      final trip = TripComputer()..add(fixAt(t0, latitude: 0));
      final speed = trip.speedFor(
        fixAt(t0.add(const Duration(seconds: 2)), latitude: 2 * degPer10m),
      );
      expect(speed, closeTo(10, 0.1));
    });

    test('reset clears the trip', () {
      final trip = TripComputer()
        ..add(fixAt(t0, speedMps: 10))
        ..add(fixAt(t0.add(const Duration(seconds: 1)), latitude: 6.9272, speedMps: 10))
        ..reset();
      expect(trip.summary, const TripSummary());
    });
  });

  group('GeolocatorLocationRepository.toFix', () {
    Position position({double speed = 15, double heading = 92}) => Position(
      latitude: 6.9,
      longitude: 79.8,
      timestamp: t0,
      accuracy: 4,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: heading,
      headingAccuracy: 0,
      speed: speed,
      speedAccuracy: 0,
    );

    test('maps speed and heading while moving', () {
      final fix = GeolocatorLocationRepository.toFix(position());
      expect(fix.speedMps, 15);
      expect(fix.headingDegrees, 92);
      expect(fix.accuracyMeters, 4);
    });

    test('drops heading while (nearly) stationary', () {
      expect(GeolocatorLocationRepository.toFix(position(speed: 0.5)).headingDegrees, isNull);
    });

    test('treats negative values as unknown', () {
      final fix = GeolocatorLocationRepository.toFix(position(speed: -1, heading: -1));
      expect(fix.speedMps, isNull);
      expect(fix.headingDegrees, isNull);
    });
  });

  group('GeolocatorLocationRepository.watch', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const updates = EventChannel('flutter.baseflow.com/geolocator_updates');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockStreamHandler(updates, null));

    test('one provider subscription is shared, and late listeners get the latest fix', () async {
      var listens = 0;
      var cancels = 0;
      late MockStreamHandlerEventSink sink;
      messenger.setMockStreamHandler(
        updates,
        MockStreamHandler.inline(
          onListen: (_, events) {
            listens++;
            sink = events;
          },
          onCancel: (_) => cancels++,
        ),
      );
      final repository = GeolocatorLocationRepository(
        const PlatformCapabilities(platform: TargetPlatform.linux),
        MockAppLogger(),
      );

      final first = <LocationFix>[];
      final a = repository.watch().listen(first.add);
      await pumpEventQueue();
      sink.success({'latitude': 6.9, 'longitude': 79.8, 'timestamp': 0, 'speed': 10.0});
      await pumpEventQueue();

      final second = <LocationFix>[];
      final b = repository.watch().listen(second.add);
      await pumpEventQueue();
      expect(listens, 1);
      expect(first.single.latitude, 6.9);
      expect(second.single.latitude, 6.9, reason: 'replayed to the late listener');

      await a.cancel();
      expect(cancels, 0, reason: 'still one listener');
      await b.cancel();
      await pumpEventQueue();
      expect(cancels, 1);
    });
  });

  group('TelemetryCubit', () {
    late FakeLocationRepository location;

    setUp(() => location = FakeLocationRepository());
    tearDown(() => location.dispose());

    TelemetryCubit build() => TelemetryCubit(location, MockAppLogger());

    test('asks for permission on start and listens once granted', () async {
      location
        ..current = LocationAvailability.denied
        ..afterRequest = LocationAvailability.available;
      final cubit = build();
      await cubit.start();
      expect(location.requestCount, 1);
      expect(cubit.state.isSearching, isTrue);

      location.emit(fixAt(t0, speedMps: 20, heading: 45));
      await pumpEventQueue();
      expect(cubit.state.speedMps, 20);
      expect(cubit.state.headingDegrees, 45);
      expect(cubit.state.isSearching, isFalse);
      await cubit.close();
    });

    test('keeps the last heading when the vehicle stops', () async {
      final cubit = build();
      await cubit.start();
      location.emit(fixAt(t0, speedMps: 20, heading: 180));
      await pumpEventQueue();
      location.emit(fixAt(t0.add(const Duration(seconds: 1)), speedMps: 0));
      await pumpEventQueue();
      expect(cubit.state.speedMps, 0);
      expect(cubit.state.headingDegrees, 180);
      await cubit.close();
    });

    test('reports denial and opens settings when blocked permanently', () async {
      location.current = LocationAvailability.deniedForever;
      final cubit = build();
      await cubit.start();
      expect(cubit.state.availability, LocationAvailability.deniedForever);
      await cubit.resolve();
      expect(location.openedSettingsFor, [LocationAvailability.deniedForever]);
      await cubit.close();
    });

    test('refresh picks up location enabled in system settings', () async {
      location.current = LocationAvailability.serviceDisabled;
      final cubit = build();
      await cubit.start();
      expect(cubit.state.isAvailable, isFalse);
      location.current = LocationAvailability.available;
      await cubit.refresh();
      expect(cubit.state.isAvailable, isTrue);
      await cubit.close();
    });

    test('a stream error re-checks availability', () async {
      final cubit = build();
      await cubit.start();
      location
        ..current = LocationAvailability.serviceDisabled
        ..fail(Exception('provider lost'));
      await pumpEventQueue();
      expect(cubit.state.availability, LocationAvailability.serviceDisabled);
      await cubit.close();
    });

    test('resetTrip clears trip figures', () async {
      final cubit = build();
      await cubit.start();
      location
        ..emit(fixAt(t0, speedMps: 10))
        ..emit(fixAt(t0.add(const Duration(seconds: 1)), latitude: 6.9272, speedMps: 10));
      await pumpEventQueue();
      expect(cubit.state.trip.distanceMeters, greaterThan(0));
      cubit.resetTrip();
      expect(cubit.state.trip, const TripSummary());
      await cubit.close();
    });
  });
}
