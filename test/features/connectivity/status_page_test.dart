import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/connectivity/domain/entities/source_status.dart';
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart';
import 'package:veltrix/features/connectivity/presentation/pages/gps_status_page.dart';
import 'package:veltrix/features/connectivity/presentation/pages/status_page.dart';
import 'package:veltrix/features/connectivity/presentation/widgets/status_card.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/domain/entities/power_status.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/connectivity_fakes.dart';
import '../../helpers/dashboard_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';

const _themes = {
  'Midnight': ThemePreferences(dayNight: DayNightMode.alwaysNight),
  'Graphite': ThemePreferences(dayNight: DayNightMode.alwaysNight, mode: AppThemeMode.dark),
  'Daylight': ThemePreferences(dayNight: DayNightMode.alwaysDay),
};

/// Mockup 11's data: a live fix with 15 of 27 satellites, network offline.
Future<TestApp> pumpStatus(
  WidgetTester tester, {
  Size size = const Size(1280, 720),
  AppSettings stored = const AppSettings(),
  LocationAvailability location = LocationAvailability.available,
  PlatformCapabilities platform = const PlatformCapabilities(platform: TargetPlatform.android),
  NetworkKind network = NetworkKind.none,
}) async {
  setMediaScreen(tester, size);
  final app = TestApp(
    stored: stored,
    location: location,
    platform: platform,
    network: FakeNetworkRepository(network),
    power: FakePowerRepository(device: const DeviceBattery(levelPercent: 82, charging: false)),
    gnss: FakeGnssRepository(isSupported: platform.canReadGnssStatus, initial: sampleSatellites()),
  );
  await app.pump(tester, initialLocation: FeatureDestination.connectivity.path);
  app.locationRepository.emit(fixAt(DateTime.now(), speedMps: 12, heading: 42, accuracy: 3));
  await tester.pump();
  await tester.pump();
  return app;
}

Finder _card(StatusSource source) => find.byKey(StatusCard.keyOf(source));

void main() {
  tearDown(getIt.reset);

  testWidgets('shows the six sources with honest pills and the available count', (tester) async {
    await pumpStatus(tester);

    expect(find.byType(StatusPage), findsOneWidget);
    for (final source in StatusSource.values) {
      expect(_card(source), findsOneWidget, reason: source.name);
    }
    expect(find.text('4 of 6 sources available'), findsOneWidget);
    expect(
      find.descendant(of: _card(StatusSource.gps), matching: find.text('LIVE')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _card(StatusSource.network), matching: find.text('OFFLINE')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _card(StatusSource.obd), matching: find.text('NOT SET UP')),
      findsOneWidget,
    );
    expect(find.textContaining('Weather and radio are paused.'), findsOneWidget);
    expect(find.textContaining('Fix '), findsOneWidget);
    // Honest data: no restart button, no invented phone.
    expect(find.text('Restart GPS'), findsNothing);
    expect(find.textContaining('Galaxy'), findsNothing);
  });

  testWidgets('GPS details opens the GPS page', (tester) async {
    final app = await pumpStatus(tester);
    await tester.tap(find.text('GPS details ›'));
    await tester.pumpAndSettle();
    expect(find.byType(GpsStatusPage), findsOneWidget);
    expect(app.gnssRepository.listens, greaterThanOrEqualTo(2));
  });

  testWidgets('settings pills open Bluetooth and Wi-Fi settings', (tester) async {
    final app = await pumpStatus(tester);
    await tester.tap(find.text('Bluetooth settings ›'));
    await tester.tap(find.text('Wi-Fi settings ›'));
    await tester.pump();
    expect(app.bluetoothRepository.openedSettings, 1);
    expect(app.networkRepository.openedSettings, 1);
  });

  testWidgets('denied location offers Location settings', (tester) async {
    final app = await pumpStatus(tester, location: LocationAvailability.deniedForever);
    expect(
      find.descendant(of: _card(StatusSource.gps), matching: find.text('DENIED')),
      findsOneWidget,
    );
    await tester.tap(find.text('Location settings ›'));
    await tester.pump();
    expect(app.locationRepository.openedSettingsFor, [LocationAvailability.deniedForever]);
  });

  testWidgets('desktop shows unavailable Bluetooth and no settings pills', (tester) async {
    await pumpStatus(tester, platform: const PlatformCapabilities(platform: TargetPlatform.macOS));
    expect(
      find.descendant(of: _card(StatusSource.bluetooth), matching: find.text('NOT AVAILABLE')),
      findsOneWidget,
    );
    expect(find.text('Bluetooth settings ›'), findsNothing);
    expect(find.text('Wi-Fi settings ›'), findsNothing);
  });

  group('status page fits every screen', () {
    for (final theme in _themes.entries) {
      for (final screen in mediaScreens.entries) {
        testWidgets('${theme.key} on ${screen.key} at 1.3x text', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpStatus(
            tester,
            size: screen.value,
            stored: AppSettings(theme: theme.value),
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(StatusPage), findsOneWidget);
        });
      }
    }
    for (final screen in mediaScreens.entries) {
      testWidgets('denied, online, at 1x on ${screen.key}', (tester) async {
        await pumpStatus(
          tester,
          size: screen.value,
          location: LocationAvailability.denied,
          network: NetworkKind.wifi,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
