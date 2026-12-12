import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/dashboard_catalog.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/domain/entities/power_status.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/pages/home_dashboard_page.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cards/compass_card.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/shared/models/dashboard_layout.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/dashboard_fakes.dart';
import '../../helpers/media_fakes.dart';
import '../../helpers/pump_app.dart';

const screens = {
  'phone portrait 390x844': Size(390, 844),
  'small phone 375x667': Size(375, 667),
  'phone landscape 844x390': Size(844, 390),
  'tablet portrait 820x1180': Size(820, 1180),
  'iPad landscape 1180x820': Size(1180, 820),
  'iPad Pro portrait 1024x1366': Size(1024, 1366),
  'head unit 800x480': Size(800, 480),
  'head unit 1024x600': Size(1024, 600),
  'head unit 1280x480': Size(1280, 480),
  'head unit 1280x720': Size(1280, 720),
  'head unit 1920x720': Size(1920, 720),
  'POS 1024x768': Size(1024, 768),
  'POS portrait 768x1024': Size(768, 1024),
  'laptop 1440x900': Size(1440, 900),
  'desktop 1920x1080': Size(1920, 1080),
  'monitor 2560x1440': Size(2560, 1440),
};

void setScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Every widget at the [variant]-th of its allowed sizes.
List<DashboardWidgetPlacement> layoutVariant(int variant) => [
  for (final kind in DashboardWidgetKind.values)
    DashboardWidgetPlacement(
      kind: kind,
      size: DashboardCatalog.sizesOf(kind)[variant % DashboardCatalog.sizesOf(kind).length],
    ),
];

TestApp liveDataApp({AppSettings stored = const AppSettings()}) => TestApp(
  stored: stored,
  weather: FakeWeatherRepository(result: Success(sampleWeather)),
  power: FakePowerRepository(device: const DeviceBattery(levelPercent: 82, charging: false)),
  media: FakeMediaSessionRepository(samplePlaying),
);

/// Feeds a fix (90 km/h heading east) and lets every widget update.
Future<void> drive(WidgetTester tester, TestApp app) async {
  app.locationRepository.emit(fixAt(DateTime(2026, 12, 12, 9), speedMps: 25, heading: 90));
  await tester.pumpAndSettle();
}

DashboardCubit dashboardCubit(WidgetTester tester) =>
    tester.element(find.byType(HomeDashboardView)).read<DashboardCubit>();

/// Layout on screen in the customization tests (1280x720 → 6 columns).
List<DashboardWidgetPlacement> displayed(WidgetTester tester) =>
    dashboardCubit(tester).state.placementsFor(6);

void main() {
  tearDown(getIt.reset);

  group('renders without overflow', () {
    for (final MapEntry(key: name, value: size) in screens.entries) {
      testWidgets('$name · default layout, waiting for data', (tester) async {
        setScreen(tester, size);
        await TestApp(location: LocationAvailability.denied).pump(tester);
        expect(find.byType(HomeDashboardPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('$name · every widget at every size, live data', (tester) async {
        setScreen(tester, size);
        for (var variant = 0; variant < 4; variant++) {
          await getIt.reset();
          final app = liveDataApp(
            stored: AppSettings(dashboard: DashboardPreferences(layout: layoutVariant(variant))),
          );
          await app.pump(tester);
          await drive(tester, app);
          expect(tester.takeException(), isNull, reason: 'layout variant $variant');
        }
      });
    }

    testWidgets('light theme, imperial units, 12-hour clock', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp(
        stored: const AppSettings(
          theme: ThemePreferences(mode: AppThemeMode.light),
          dashboard: DashboardPreferences(use24HourClock: false),
          general: GeneralSettings(units: UnitSystem.imperial),
        ),
      );
      await app.pump(tester);
      await drive(tester, app);
      expect(find.text('56'), findsOneWidget); // 25 m/s in mph
      expect(find.text('85°'), findsOneWidget); // 29.4 °C in °F
      expect(tester.takeException(), isNull);
    });

    testWidgets('large text (1.3x) on a short head unit', (tester) async {
      setScreen(tester, const Size(1024, 600));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = liveDataApp();
      await app.pump(tester);
      await drive(tester, app);
      expect(tester.takeException(), isNull);
    });
  });

  group('real data', () {
    testWidgets('speed, heading, weather and battery appear once data flows', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);

      expect(find.text('Searching for GPS…'), findsWidgets);
      await drive(tester, app);

      expect(find.text('90'), findsOneWidget); // 25 m/s = 90 km/h
      expect(find.text('090°'), findsOneWidget);
      expect(find.text('E'), findsOneWidget);
      expect(find.text('29°'), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);
      expect(find.text('Midnight Drive (Extended Mix)'), findsOneWidget);
      expect(app.weatherRepository.requests, hasLength(1));
    });

    testWidgets('vehicle voltage replaces device battery when available', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await TestApp(
        power: FakePowerRepository(
          device: const DeviceBattery(levelPercent: 50, charging: false),
          voltage: 12.1,
        ),
      ).pump(tester);
      expect(find.text('12.1 V'), findsOneWidget);
      expect(find.text('Vehicle battery low'), findsOneWidget);
      expect(find.text('50%'), findsNothing);
    });

    testWidgets('mini player controls reach the media session', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final media = FakeMediaSessionRepository(samplePlaying);
      await TestApp(
        stored: const AppSettings(
          dashboard: DashboardPreferences(
            layout: [
              DashboardWidgetPlacement(
                kind: DashboardWidgetKind.media,
                size: DashboardWidgetSize.large,
              ),
            ],
          ),
        ),
        media: media,
      ).pump(tester);
      await tester.tap(find.byTooltip('Pause'));
      await tester.tap(find.byTooltip('Next'));
      expect(media.commands.map((c) => c.$2), [MediaCommand.pause, MediaCommand.next]);
      expect(media.commands.first.$1, sampleSession.id);
    });

    testWidgets('denied location explains itself and asks again on tap', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = TestApp(location: LocationAvailability.denied);
      await app.pump(tester);
      final requestsAtStart = app.locationRepository.requestCount;

      expect(find.text('Tap to allow location'), findsWidgets);
      await tester.tap(find.text('Tap to allow location').first);
      await tester.pumpAndSettle();
      expect(app.locationRepository.requestCount, requestsAtStart + 1);
    });

    testWidgets('tapping the clock toggles 12/24-hour and saves', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = TestApp();
      await app.pump(tester);
      expect(dashboardCubit(tester).state.use24HourClock, isTrue);

      await tester.tap(find.bySemanticsLabel(RegExp('^Clock')));
      await tester.pumpAndSettle();
      expect(dashboardCubit(tester).state.use24HourClock, isFalse);
      verify(() => app.repository.saveDashboard(any())).called(1);
    });

    testWidgets('navigation tile opens the navigation module', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp().pump(tester);
      await tester.tap(find.text('Navigate'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.navigation.path);
    });
  });

  group('customization', () {
    Future<TestApp> editing(WidgetTester tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = TestApp();
      await app.pump(tester);
      await tester.tap(find.byTooltip('Customize dashboard'));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('long-pressing a widget enters edit mode', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await TestApp().pump(tester);
      await tester.longPress(find.text('Navigate'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      expect(dashboardCubit(tester).state.editing, isTrue);
    });

    testWidgets('remove a widget, then add it back from the sheet', (tester) async {
      final app = await editing(tester);

      await tester.tap(find.byTooltip('Remove Compass'));
      await tester.pumpAndSettle();
      expect(find.byType(CompassCard), findsNothing);
      verify(() => app.repository.saveDashboard(any())).called(1);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compass'));
      await tester.pumpAndSettle();
      expect(find.byType(CompassCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('resize cycles the widget size', (tester) async {
      await editing(tester);
      final before = displayed(tester).firstWhere((p) => p.kind == DashboardWidgetKind.clock);
      await tester.tap(find.byTooltip(RegExp('^Resize to')).at(1)); // clock is second
      await tester.pumpAndSettle();
      final after = displayed(tester).firstWhere((p) => p.kind == DashboardWidgetKind.clock);
      expect(after.size, DashboardCatalog.nextSize(DashboardWidgetKind.clock, before.size));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dragging a widget onto another moves it there', (tester) async {
      await editing(tester);
      final kinds = displayed(tester).map((p) => p.kind).toList();
      final from = find.byTooltip('Remove Compass');
      final to = find.byTooltip('Remove Clock');

      final gesture = await tester.startGesture(tester.getCenter(from) - const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 400)); // long-press delay
      await gesture.moveTo(tester.getCenter(to) - const Offset(0, 40));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      final reordered = displayed(tester).map((p) => p.kind).toList();
      expect(
        reordered.indexOf(DashboardWidgetKind.compass),
        kinds.indexOf(DashboardWidgetKind.clock),
      );
    });

    testWidgets('choosing favorites updates the shortcuts', (tester) async {
      final app = await editing(tester);
      await tester.tap(find.byTooltip('Choose favorites'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Media'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(dashboardCubit(tester).state.favoriteIds, isNot(contains('module:media')));
      verify(() => app.repository.saveFavoriteApps(any())).called(1);
    });

    testWidgets('reset asks first, then restores the default layout', (tester) async {
      await editing(tester);
      await tester.tap(find.byTooltip('Remove Compass'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Reset dashboard?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
      await tester.pumpAndSettle();

      expect(dashboardCubit(tester).state.isDefaultLayout, isTrue);
      expect(displayed(tester), DashboardCatalog.defaultWideLayout);
    });

    testWidgets('system back leaves edit mode instead of the launcher', (tester) async {
      await editing(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(dashboardCubit(tester).state.editing, isFalse);
      expect(find.byType(HomeDashboardPage), findsOneWidget);
    });

    testWidgets('an empty dashboard offers to add a widget', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await TestApp(
        stored: const AppSettings(dashboard: DashboardPreferences(layout: [])),
      ).pump(tester);
      expect(find.text('Your dashboard is empty'), findsOneWidget);
      await tester.tap(find.text('Add widget'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Speedometer'));
      await tester.pumpAndSettle();
      expect(dashboardCubit(tester).state.placements, hasLength(1));
    });
  });

  testWidgets('initial route lands on the dashboard', (tester) async {
    final router = await TestApp().pump(tester);
    expect(router.state.uri.path, AppRoutes.home);
    expect(find.byType(HomeDashboardPage), findsOneWidget);
  });
}
