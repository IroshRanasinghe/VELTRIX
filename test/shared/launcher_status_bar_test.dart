import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/shared/components/launcher_status_bar.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../helpers/connectivity_fakes.dart';
import '../helpers/dashboard_fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/screens.dart';
import '../helpers/vehicle_fakes.dart';

const _aqua = VehicleProfile(
  makeId: 'toyota',
  modelId: 'aqua',
  year: 2013,
  variantId: 'hybrid',
  paintId: 'gray-metallic',
);

Finder pill(StatusBarPill p) => find.byKey(LauncherStatusBar.keyOf(p));

String pillText(WidgetTester tester, StatusBarPill p) => tester
    .widgetList<Text>(find.descendant(of: pill(p), matching: find.byType(Text)))
    .map((t) => t.data)
    .join(' ');

/// Home with a live fix, 15 satellites in it, Wi-Fi and a saved Aqua.
TestApp liveApp({
  AppSettings stored = const AppSettings(),
  PlatformCapabilities platform = const PlatformCapabilities(platform: TargetPlatform.android),
  bool car = true,
  bool satellites = true,
}) => TestApp(
  stored: stored,
  platform: platform,
  vehicleProfiles: FakeVehicleProfileRepository(car ? _aqua : null),
  network: FakeNetworkRepository(NetworkKind.wifi),
  gnss: FakeGnssRepository(
    isSupported: platform.canReadGnssStatus,
    initial: satellites ? sampleSatellites() : null,
  ),
);

Future<void> pumpHome(WidgetTester tester, TestApp app) async {
  await app.pump(tester, initialLocation: AppRoutes.home);
  app.locationRepository.emit(fixAt(DateTime.now(), accuracy: 3));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  tearDown(getIt.reset);

  testWidgets('status bar shows car name, clock and pills', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await pumpHome(tester, liveApp());

    final bar = find.byType(LauncherStatusBar);
    expect(bar, findsOneWidget);
    expect(tester.getSize(bar).height, 64);
    expect(find.descendant(of: bar, matching: find.text('Toyota Aqua')), findsOneWidget);
    expect(find.byKey(LauncherStatusBar.clockKey), findsOneWidget);
    for (final p in StatusBarPill.values) {
      expect(pill(p), findsOneWidget, reason: p.name);
    }
    expect(pillText(tester, StatusBarPill.gps), contains('15'));
    expect(pillText(tester, StatusBarPill.volume), contains('60')); // 9 of 15 steps
    expect(pillText(tester, StatusBarPill.dayNight), 'Auto · Night');
    expect(tester.takeException(), isNull);
  });

  testWidgets('no saved car shows VELTRIX', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await pumpHome(tester, liveApp(car: false));
    expect(
      find.descendant(of: find.byType(LauncherStatusBar), matching: find.text('VELTRIX')),
      findsOneWidget,
    );
  });

  testWidgets('clock honours the 12-hour setting', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await pumpHome(
      tester,
      liveApp(stored: const AppSettings(dashboard: DashboardPreferences(use24HourClock: false))),
    );
    final period = DateTime.now().hour < 12 ? 'AM' : 'PM';
    expect(
      find.descendant(of: find.byKey(LauncherStatusBar.clockKey), matching: find.text(period)),
      findsOneWidget,
    );
  });

  testWidgets('GPS pill opens GPS status', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = liveApp();
    final router = await app.pump(tester, initialLocation: AppRoutes.home);
    await tester.tap(pill(StatusBarPill.gps));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.gpsStatus);
  });

  testWidgets('Bluetooth and network pills open Status; day/night opens Appearance', (
    tester,
  ) async {
    setMediaScreen(tester, const Size(1280, 720));
    final router = await liveApp().pump(tester, initialLocation: AppRoutes.home);
    for (final (p, path) in [
      (StatusBarPill.bluetooth, FeatureDestination.connectivity.path),
      (StatusBarPill.network, FeatureDestination.connectivity.path),
      (StatusBarPill.dayNight, SettingsGroup.appearance.path),
    ]) {
      await tester.tap(pill(p));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, path, reason: p.name);
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('no fix shows dash in GPS pill', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await liveApp(satellites: false).pump(tester, initialLocation: AppRoutes.home);
    expect(pillText(tester, StatusBarPill.gps), '—');
  });

  testWidgets('volume pill is hidden where media volume is not controllable', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = liveApp(platform: const PlatformCapabilities(platform: TargetPlatform.macOS));
    app.audioRepository.status = null; // what PlatformAudioRepository reports off Android
    await app.pump(tester, initialLocation: AppRoutes.home);
    expect(pill(StatusBarPill.volume), findsNothing);
    expect(pillText(tester, StatusBarPill.gps), '—');
  });

  testWidgets('fixed day/night modes read Day or Night', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await liveApp(
      stored: const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysDay)),
    ).pump(tester, initialLocation: AppRoutes.home);
    expect(pillText(tester, StatusBarPill.dayNight), 'Day');
  });

  testWidgets('compact status bar is 48 dp on short head units', (tester) async {
    setMediaScreen(tester, const Size(1280, 480));
    await pumpHome(tester, liveApp());
    final bar = find.byType(LauncherStatusBar);
    expect(tester.getSize(bar).height, 48);
    expect(find.descendant(of: bar, matching: find.textContaining('Toyota Aqua')), findsOneWidget);
  });

  group('fits', () {
    const sizes = [Size(800, 480), Size(844, 390), Size(1024, 600), Size(1280, 480)];
    const themes = {
      'Midnight': ThemePreferences(dayNight: DayNightMode.alwaysNight),
      'Graphite': ThemePreferences(dayNight: DayNightMode.alwaysNight, mode: AppThemeMode.dark),
      'Daylight': ThemePreferences(dayNight: DayNightMode.alwaysDay),
    };
    for (final MapEntry(key: name, value: theme) in themes.entries) {
      testWidgets('short screens at 1.3x text · $name', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (final size in sizes) {
          setMediaScreen(tester, size);
          await getIt.reset();
          await pumpHome(tester, liveApp(stored: AppSettings(theme: theme)));
          expect(find.byType(LauncherStatusBar), findsOneWidget);
          expect(tester.takeException(), isNull, reason: '$size');
        }
      });
    }
  });
}
