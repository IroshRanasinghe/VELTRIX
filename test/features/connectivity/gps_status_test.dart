import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/connectivity/domain/entities/satellite_signal.dart';
import 'package:veltrix/features/connectivity/presentation/bloc/gps_status_cubit.dart';
import 'package:veltrix/features/connectivity/presentation/pages/gps_status_page.dart';
import 'package:veltrix/features/connectivity/presentation/widgets/satellite_chart.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/connectivity_fakes.dart';
import '../../helpers/dashboard_fakes.dart';
import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';

const _android = PlatformCapabilities(platform: TargetPlatform.android);
const _macOS = PlatformCapabilities(platform: TargetPlatform.macOS);

Future<TestApp> _pumpGps(
  WidgetTester tester, {
  Size size = const Size(1280, 720),
  AppSettings stored = const AppSettings(),
  PlatformCapabilities platform = _android,
  LocationAvailability location = LocationAvailability.available,
  bool withFix = true,
  bool gnssPermissionMissing = false,
}) async {
  setMediaScreen(tester, size);
  final app = TestApp(
    stored: stored,
    platform: platform,
    location: location,
    gnss: FakeGnssRepository(
      isSupported: platform.canReadGnssStatus,
      initial: sampleSatellites(),
      permissionMissing: gnssPermissionMissing,
    ),
  );
  await app.pump(tester, initialLocation: AppRoutes.gpsStatus);
  if (withFix) {
    app.locationRepository.emit(fixAt(DateTime.now(), speedMps: 0, accuracy: 3));
  }
  await tester.pump();
  await tester.pump();
  return app;
}

void main() {
  group('GpsStatusCubit', () {
    test('listens to satellites and fixes, sorted used-first by strength', () async {
      final location = FakeLocationRepository();
      final gnss = FakeGnssRepository();
      final cubit = GpsStatusCubit(gnss, location, MockAppLogger());
      addTearDown(cubit.close);
      await cubit.start();
      gnss.emit(const [
        SatelliteSignal(svid: 1, constellation: 'gps', cn0: 20, usedInFix: false),
        SatelliteSignal(svid: 2, constellation: 'gps', cn0: 30, usedInFix: true),
        SatelliteSignal(svid: 3, constellation: 'gps', cn0: 40, usedInFix: true),
        SatelliteSignal(svid: 4, constellation: 'gps', cn0: 35, usedInFix: false),
      ]);
      location.emit(fixAt(DateTime.utc(2026, 12, 12), speedMps: 2, accuracy: 4));
      await pumpEventQueue();

      final state = cubit.state;
      expect(state.supported, isTrue);
      expect(state.satellites.map((s) => s.svid), [3, 2, 4, 1]);
      expect(state.usedCount, 2);
      expect(state.bestSignal, 40);
      expect(state.accuracyM, 4);
      expect(state.speedMps, 2);
      expect(state.lastFix, DateTime.utc(2026, 12, 12));
    });

    test('unsupported platform never listens for satellites', () async {
      final gnss = FakeGnssRepository(isSupported: false);
      final cubit = GpsStatusCubit(gnss, FakeLocationRepository(), MockAppLogger());
      addTearDown(cubit.close);
      await cubit.start();
      expect(cubit.state.supported, isFalse);
      expect(gnss.listens, 0);
    });

    test('location going away clears satellites and stops listening', () async {
      final location = FakeLocationRepository();
      final gnss = FakeGnssRepository(initial: sampleSatellites());
      final cubit = GpsStatusCubit(gnss, location, MockAppLogger());
      addTearDown(cubit.close);
      await cubit.start();
      await pumpEventQueue();
      expect(cubit.state.satellites, hasLength(27));

      location.current = LocationAvailability.serviceDisabled;
      await cubit.start(); // as on resume
      expect(cubit.state.availability, LocationAvailability.serviceDisabled);
      expect(cubit.state.satellites, isEmpty);

      gnss.emit(sampleSatellites(used: 4, heard: 6));
      await pumpEventQueue();
      expect(cubit.state.satellites, isEmpty, reason: 'no longer listening');

      location.current = LocationAvailability.available;
      await cubit.start();
      await pumpEventQueue();
      expect(cubit.state.satellites, hasLength(6), reason: 'listens again');
    });

    test('approximate location only: gnssBlocked, then cleared when satellites arrive', () async {
      final location = FakeLocationRepository();
      final gnss = FakeGnssRepository(initial: sampleSatellites(), permissionMissing: true);
      final logger = MockAppLogger();
      final cubit = GpsStatusCubit(gnss, location, logger);
      addTearDown(cubit.close);
      await cubit.start();
      await pumpEventQueue();
      expect(cubit.state.gnssBlocked, isTrue);
      expect(cubit.state.satellites, isEmpty);

      gnss.permissionMissing = false; // precise location granted in settings
      await cubit.start(); // as on resume
      await pumpEventQueue();
      expect(cubit.state.gnssBlocked, isFalse);
      expect(cubit.state.satellites, hasLength(27));
    });

    test('denied location does not listen', () async {
      final gnss = FakeGnssRepository();
      final cubit = GpsStatusCubit(
        gnss,
        FakeLocationRepository(current: LocationAvailability.denied),
        MockAppLogger(),
      );
      addTearDown(cubit.close);
      await cubit.start();
      expect(cubit.state.availability, LocationAvailability.denied);
      expect(gnss.listens, 0);
    });
  });

  group('GPS page', () {
    tearDown(getIt.reset);

    testWidgets('shows the tiles, chart, legend and the health note', (tester) async {
      await _pumpGps(tester);
      expect(find.text('Working · 15 satellites used'), findsOneWidget);
      expect(find.text('± 3 m'), findsOneWidget);
      expect(find.text('now'), findsOneWidget);
      expect(find.textContaining('15 / 27', findRichText: true), findsOneWidget);
      expect(find.textContaining('41 dB-Hz', findRichText: true), findsOneWidget);
      expect(find.byKey(SatelliteChart.usedBarKey), findsNWidgets(15));
      expect(find.byKey(SatelliteChart.heardBarKey), findsNWidgets(12));
      expect(find.text('used for position'), findsOneWidget);
      expect(find.textContaining('GPS is healthy'), findsOneWidget);
      expect(find.text('Speed 0 km/h'), findsOneWidget);
      // Honest data: no restart and no counters Android doesn't report.
      expect(find.text('Restart GPS'), findsNothing);
      expect(find.textContaining('restarts'), findsNothing);
      expect(find.textContaining('first fix'), findsNothing);
    });

    testWidgets('gps page shows unavailable chart on non-Android', (tester) async {
      await _pumpGps(tester, platform: _macOS);
      expect(find.text('Not available on this device'), findsOneWidget);
      expect(find.byType(SatelliteChart), findsNothing);
      expect(find.text('Working · ± 3 m'), findsOneWidget);
      expect(find.text('± 3 m'), findsOneWidget, reason: 'accuracy is still real');
      expect(find.textContaining('satellites used'), findsNothing);
      expect(find.textContaining('GPS is healthy'), findsNothing);
      expect(find.textContaining('doesn’t show satellites'), findsOneWidget);
    });

    testWidgets(
      'Android with approximate location only: working with accuracy, and why no satellites',
      (tester) async {
        final app = await _pumpGps(tester, gnssPermissionMissing: true);
        expect(find.text('Working · ± 3 m'), findsOneWidget);
        expect(find.textContaining('0 satellites'), findsNothing);
        expect(find.textContaining('GPS is healthy'), findsNothing);
        expect(find.text('No satellites heard yet'), findsNothing);
        expect(find.text('Satellite detail needs precise location'), findsOneWidget);
        expect(find.byType(SatelliteChart), findsNothing);

        // The chart's own Location settings action (the details panel has one too).
        await tester.tap(find.text('Location settings').last);
        await tester.pump();
        expect(app.locationRepository.openedSettingsFor, [LocationAvailability.available]);
      },
    );

    testWidgets('a fresh fix with no satellites in it never says 0 satellites used', (
      tester,
    ) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = TestApp(
        platform: _android,
        gnss: FakeGnssRepository(initial: sampleSatellites(used: 0, heard: 5)),
      );
      await app.pump(tester, initialLocation: AppRoutes.gpsStatus);
      app.locationRepository.emit(fixAt(DateTime.now(), speedMps: 0, accuracy: 12));
      await tester.pump();
      await tester.pump();
      expect(find.text('Working · ± 12 m'), findsOneWidget);
      expect(find.textContaining('0 satellites'), findsNothing);
      expect(find.textContaining('GPS is healthy'), findsNothing);
    });

    testWidgets('Location settings opens the system screen', (tester) async {
      final app = await _pumpGps(tester, location: LocationAvailability.serviceDisabled);
      expect(find.text('Location off'), findsOneWidget);
      await tester.tap(find.text('Location settings'));
      await tester.pump();
      expect(app.locationRepository.openedSettingsFor, [LocationAvailability.serviceDisabled]);
    });

    testWidgets('without a fix it says it is searching, not working', (tester) async {
      await _pumpGps(tester, withFix: false);
      expect(find.text('Searching · 27 heard'), findsOneWidget);
      expect(find.text('—'), findsWidgets);
      expect(find.textContaining('GPS is healthy'), findsNothing);
    });

    group('gps status page fits every screen', () {
      for (final theme in {
        'Midnight': const ThemePreferences(dayNight: DayNightMode.alwaysNight),
        'Graphite': const ThemePreferences(
          dayNight: DayNightMode.alwaysNight,
          mode: AppThemeMode.dark,
        ),
        'Daylight': const ThemePreferences(dayNight: DayNightMode.alwaysDay),
      }.entries) {
        for (final screen in mediaScreens.entries) {
          testWidgets('${theme.key} on ${screen.key} at 1.3x text', (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = 1.3;
            addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
            await _pumpGps(
              tester,
              size: screen.value,
              stored: AppSettings(theme: theme.value),
            );
            expect(tester.takeException(), isNull);
            expect(find.byType(GpsStatusPage), findsOneWidget);
          });
        }
      }
      for (final screen in mediaScreens.entries) {
        testWidgets('approximate location only at 1.3x on ${screen.key}', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _pumpGps(tester, size: screen.value, gnssPermissionMissing: true);
          expect(tester.takeException(), isNull);
        });
      }
      for (final screen in mediaScreens.entries) {
        testWidgets('unsupported at 1x on ${screen.key}', (tester) async {
          await _pumpGps(tester, size: screen.value, platform: _macOS);
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
