import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/app/theme/app_tokens.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/connectivity/domain/repositories/network_repository.dart';
import 'package:veltrix/features/dashboard/presentation/formatting/dashboard_format.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/home_top_strip.dart';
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
  bool gnssPermissionMissing = false,
}) => TestApp(
  stored: stored,
  platform: platform,
  vehicleProfiles: FakeVehicleProfileRepository(car ? _aqua : null),
  network: FakeNetworkRepository(NetworkKind.wifi),
  gnss: FakeGnssRepository(
    isSupported: platform.canReadGnssStatus,
    initial: satellites ? sampleSatellites() : null,
    permissionMissing: gnssPermissionMissing,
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

  testWidgets('short head units have no status bar, only the greeting and clock (mockup 25)', (
    tester,
  ) async {
    for (final size in const [Size(1280, 480), Size(800, 480), Size(844, 390)]) {
      setMediaScreen(tester, size);
      await getIt.reset();
      await pumpHome(tester, liveApp());
      expect(find.byType(LauncherStatusBar), findsNothing, reason: '$size');
      expect(find.byType(HomeTopStrip), findsOneWidget, reason: '$size');
      expect(
        find.textContaining(' · ${DashboardFormat.date(DateTime.now(), short: true)}'),
        findsOneWidget,
      );
    }
  });

  testWidgets(
    'GPS pill without a satellite count but a live fix shows Ion and the accuracy · macOS',
    (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final app = liveApp(platform: const PlatformCapabilities(platform: TargetPlatform.macOS));
      await pumpHome(tester, app);
      final colors = Theme.of(tester.element(find.byType(LauncherStatusBar))).colorScheme;
      expect(pillText(tester, StatusBarPill.gps), '± 3 m');
      expect(
        tester
            .widget<Icon>(find.descendant(of: pill(StatusBarPill.gps), matching: find.byType(Icon)))
            .color,
        colors.primary,
      );
      expect(
        tester.getSemantics(pill(StatusBarPill.gps)).label,
        'GPS: working, accuracy ± 3 m. Open GPS status',
      );
    },
  );

  testWidgets(
    'GPS pill with approximate location only (no satellites) still reads live · Android',
    (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await pumpHome(tester, liveApp(gnssPermissionMissing: true));
      expect(pillText(tester, StatusBarPill.gps), '± 3 m');
      expect(tester.getSemantics(pill(StatusBarPill.gps)).label, isNot(contains('no fix')));
    },
  );

  testWidgets('GPS pill semantics say why it is not live', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await liveApp(satellites: false).pump(tester, initialLocation: AppRoutes.home);
    expect(tester.getSemantics(pill(StatusBarPill.gps)).label, 'GPS: Searching. Open GPS status');
  });

  testWidgets('volume pill opens Media, where the volume control is', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final router = await liveApp().pump(tester, initialLocation: AppRoutes.home);
    expect(tester.getSemantics(pill(StatusBarPill.volume)).label, 'Volume 60 percent. Open Media');
    await tester.tap(pill(StatusBarPill.volume));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, FeatureDestination.media.path);
  });

  testWidgets('a double tap on a pill opens one page, not two', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final router = await liveApp().pump(tester, initialLocation: AppRoutes.home);
    await tester.tap(pill(StatusBarPill.bluetooth));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(pill(StatusBarPill.bluetooth), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, FeatureDestination.connectivity.path);
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home, reason: 'only one page was pushed');

    // Back on Home, the pills work again.
    await tester.tap(pill(StatusBarPill.bluetooth));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, FeatureDestination.connectivity.path);
  });

  testWidgets('Bluetooth and network pills stay muted; GPS with a fix and day/night use Ion', (
    tester,
  ) async {
    setMediaScreen(tester, const Size(1280, 720));
    await pumpHome(tester, liveApp());
    final colors = Theme.of(tester.element(find.byType(LauncherStatusBar))).colorScheme;
    Color? iconColor(StatusBarPill p) =>
        tester.widget<Icon>(find.descendant(of: pill(p), matching: find.byType(Icon))).color;
    expect(iconColor(StatusBarPill.bluetooth), colors.onSurfaceVariant);
    expect(iconColor(StatusBarPill.network), colors.onSurfaceVariant);
    expect(iconColor(StatusBarPill.gps), colors.primary);
    expect(iconColor(StatusBarPill.dayNight), colors.primary);
  });

  for (final (size, clockKey) in const [
    (Size(1280, 720), LauncherStatusBar.clockKey),
    (Size(1280, 480), HomeTopStrip.clockKey),
    (Size(390, 844), HomeTopStrip.clockKey),
  ]) {
    testWidgets('tapping the clock toggles 12/24-hour · $size', (tester) async {
      setMediaScreen(tester, size);
      final app = liveApp();
      await pumpHome(tester, app);
      final clock = find.byKey(clockKey);
      final period = DateTime.now().hour < 12 ? 'AM' : 'PM';
      expect(find.descendant(of: clock, matching: find.text(period)), findsNothing);
      await tester.tap(clock);
      await tester.pump();
      expect(find.descendant(of: clock, matching: find.text(period)), findsOneWidget);
      verify(() => app.repository.saveDashboard(any())).called(1);
    });
  }

  group('touch targets', () {
    Future<void> expectTargets(WidgetTester tester, Size size) async {
      setMediaScreen(tester, size);
      await getIt.reset();
      await pumpHome(tester, liveApp());
      final short = size.height < 520;
      for (final finder in [
        if (short) find.byKey(HomeTopStrip.clockKey) else find.byKey(LauncherStatusBar.clockKey),
        if (!short)
          for (final p in StatusBarPill.values) pill(p),
      ]) {
        final rect = tester.getRect(finder);
        expect(
          rect.width,
          greaterThanOrEqualTo(AppSpacing.minTouchTarget),
          reason: '$size $finder',
        );
        expect(
          rect.height,
          greaterThanOrEqualTo(AppSpacing.minTouchTarget),
          reason: '$size $finder',
        );
      }
      expect(tester.takeException(), isNull);
    }

    testWidgets('pill and clock hit boxes are at least 56x56 at 1x', (tester) async {
      for (final size in const [
        Size(1280, 720),
        Size(1024, 600),
        Size(1280, 480),
        Size(800, 480),
      ]) {
        await expectTargets(tester, size);
      }
    });

    testWidgets('pill and clock hit boxes are at least 56x56 at 1.3x text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in const [
        Size(1280, 720),
        Size(1024, 600),
        Size(1280, 480),
        Size(853, 480),
        Size(800, 480),
      ]) {
        await expectTargets(tester, size);
      }
    });
  });

  testWidgets('works without Home\'s cubits (only app-wide ones)', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = liveApp();
    addTearDown(app.deviceStatusCubit.close);
    addTearDown(app.dayNightCubit.close);
    addTearDown(app.myVehicleCubit.close);
    addTearDown(app.themeCubit.close);
    var toggles = 0;
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: app.themeCubit),
          BlocProvider.value(value: app.dayNightCubit),
          BlocProvider.value(value: app.myVehicleCubit),
          BlocProvider.value(value: app.deviceStatusCubit),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                LauncherStatusBar(
                  use24HourClock: false,
                  onToggleClock: () => toggles++,
                  volumePercent: 42,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(pillText(tester, StatusBarPill.volume), '42');
    expect(find.text('VELTRIX'), findsOneWidget);
    await tester.tap(find.byKey(LauncherStatusBar.clockKey));
    expect(toggles, 1);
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
          // Only 1024×600 is tall enough for the status bar; the rest show
          // mockup 25's greeting and clock.
          expect(find.byType(size.height < 520 ? HomeTopStrip : LauncherStatusBar), findsOneWidget);
          expect(tester.takeException(), isNull, reason: '$size');
        }
      });
    }
  });
}
