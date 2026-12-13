import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/app/theme/app_tokens.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/responsive/screen_info.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/dashboard_catalog.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/domain/entities/power_status.dart';
import 'package:veltrix/features/dashboard/domain/entities/trip_summary.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/weather_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/formatting/dashboard_format.dart';
import 'package:veltrix/features/dashboard/presentation/layout/home_layout.dart';
import 'package:veltrix/features/dashboard/presentation/pages/home_dashboard_page.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/atlas/atlas_content.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/atlas/map_card.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/atlas/quick_places.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cards/favorites_card.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cards/home_weather_card.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cards/weather_card.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cockpit/cockpit_content.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cockpit/speed_gauge.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/dashboard_tile.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/dashboard_widget_info.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/hero/destination_bar.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/hero/hero_header.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/hero/hero_panel.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/hero/speed_block.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/hero/trip_stats.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/hero/vehicle_stage.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/home_common.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/home_top_strip.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/launcher_navigation.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/media_panel.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/tile_area.dart';
import 'package:veltrix/features/media/domain/entities/media_app.dart';
import 'package:veltrix/features/media/domain/entities/media_session.dart';
import 'package:veltrix/features/media/domain/media_catalog.dart';
import 'package:veltrix/features/navigation/domain/maps_launcher.dart';
import 'package:veltrix/features/places/domain/entities/saved_place.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/settings/presentation/widgets/layout_style_card.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/features/vehicle/presentation/widgets/vehicle_preview.dart';
import 'package:veltrix/shared/components/launcher_status_bar.dart';
import 'package:veltrix/shared/components/veltrix_mark.dart';
import 'package:veltrix/shared/models/dashboard_layout.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/dashboard_fakes.dart';
import '../../helpers/media_fakes.dart';
import '../../helpers/navigation_fakes.dart';
import '../../helpers/places_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';
import '../../helpers/vehicle_fakes.dart';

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

/// Toyota Aqua in Gray Metallic: the car of mockup 02.
const aqua = VehicleProfile(
  makeId: 'toyota',
  modelId: 'aqua',
  year: 2013,
  variantId: 'hybrid',
  paintId: 'gray-metallic',
);

void setScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Every tile kind at the [variant]-th of its allowed sizes.
List<DashboardWidgetPlacement> layoutVariant(int variant) => [
  for (final kind in DashboardCatalog.tileKinds)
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

/// Drives 80 minutes at 30 m/s (144 km) in 30 s steps.
Future<void> longTrip(WidgetTester tester, TestApp app) async {
  final start = DateTime(2026, 12, 12, 9);
  for (var i = 0; i <= 160; i++) {
    app.locationRepository.emit(
      fixAt(
        start.add(Duration(seconds: 30 * i)),
        latitude: 6.9271 + i * 900 / 111195,
        speedMps: 30,
        heading: 0,
      ),
    );
  }
  await tester.pumpAndSettle();
}

DashboardCubit dashboardCubit(WidgetTester tester) =>
    tester.element(find.byType(HomeDashboardView)).read<DashboardCubit>();

/// Tile layout on screen (the tile area is a 2-column grid).
List<DashboardWidgetPlacement> displayed(WidgetTester tester) =>
    dashboardCubit(tester).state.placementsFor(2);

void main() {
  tearDown(getIt.reset);

  group('layout selection', () {
    HomeLayout layoutFor(Size size) => HomeLayout.of(ScreenInfo(size: size));

    test('each screen class gets its own composition', () {
      expect(layoutFor(const Size(390, 844)), HomeLayout.phone);
      expect(layoutFor(const Size(768, 1024)), HomeLayout.tabletPortrait);
      expect(layoutFor(const Size(844, 390)), HomeLayout.compactLandscape);
      expect(layoutFor(const Size(1280, 480)), HomeLayout.compactLandscape);
      expect(layoutFor(const Size(800, 480)), HomeLayout.compactLandscape);
      expect(layoutFor(const Size(1024, 600)), HomeLayout.wide);
      expect(layoutFor(const Size(1920, 720)), HomeLayout.wide);
      expect(layoutFor(const Size(1024, 768)), HomeLayout.wide);
      expect(layoutFor(const Size(2560, 1440)), HomeLayout.wide);
    });

    testWidgets('landscape uses the rail, portrait the bottom bar', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await TestApp().pump(tester);
      expect(find.byType(LauncherRail), findsOneWidget);
      expect(find.byType(LauncherBottomBar), findsNothing);

      await getIt.reset();
      setScreen(tester, const Size(390, 844));
      await TestApp().pump(tester);
      expect(find.byType(LauncherBottomBar), findsOneWidget);
      expect(find.byType(LauncherRail), findsNothing);
    });

    testWidgets('short head units show tiles as a chip strip', (tester) async {
      setScreen(tester, const Size(1280, 480));
      await liveDataApp().pump(tester);
      expect(find.byType(TileChipStrip), findsOneWidget);
      expect(find.byType(TileArea), findsNothing);
      expect(find.text('82%'), findsOneWidget); // battery chip
    });
  });

  group('short landscape (mockup 25)', () {
    testWidgets('no status bar: a greeting · date line and the clock; the rail carries the mark', (
      tester,
    ) async {
      setScreen(tester, const Size(1280, 480));
      await liveDataApp().pump(tester);
      expect(find.byType(LauncherStatusBar), findsNothing);
      expect(find.byType(HomeTopStrip), findsOneWidget);
      final now = DateTime.now();
      expect(
        find.text('${greetingFor(now)} · ${DashboardFormat.date(now, short: true)}'),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(LauncherRail), matching: find.byType(VeltrixMark)),
        findsOneWidget,
      );
      final clock = tester.getRect(find.byKey(HomeTopStrip.clockKey));
      expect(clock.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(clock.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(clock.right, greaterThan(1280 - 40), reason: 'clock at the right');
    });

    testWidgets('chips in mockup order: battery, weather, heading, Favourites, Edit', (
      tester,
    ) async {
      setScreen(tester, const Size(1280, 480));
      final app = liveDataApp();
      await app.pump(tester);
      await drive(tester, app);
      final labels = ['82%', '29° Partly cloudy', 'E 90°', 'Favourites', 'Edit'];
      final xs = [for (final l in labels) tester.getCenter(find.text(l)).dx];
      expect(xs, orderedEquals([...xs]..sort()), reason: '$labels at $xs');
      for (final label in labels) {
        final chip = find.ancestor(of: find.text(label), matching: find.byType(Semantics)).first;
        expect(tester.getSize(chip).height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      }
    });

    testWidgets('without a fix the heading chip says — and opens Status', (tester) async {
      setScreen(tester, const Size(1280, 480));
      final router = await liveDataApp().pump(tester);
      final heading = find.bySemanticsLabel('Heading unavailable. Open status');
      expect(heading, findsOneWidget);
      await tester.tap(heading);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.connectivity.path);
    });

    testWidgets('Favourites opens the shortcuts, and a shortcut opens its module', (tester) async {
      setScreen(tester, const Size(1280, 480));
      final router = await liveDataApp().pump(tester);
      await tester.tap(find.text('Favourites'));
      await tester.pumpAndSettle();
      expect(find.byType(FavoritesCard), findsOneWidget);
      final first = DashboardShortcut.resolve(dashboardCubit(tester).state.favoriteIds).first;
      await tester.tap(
        find.descendant(of: find.byType(FavoritesCard), matching: find.text(first.label)),
      );
      await tester.pumpAndSettle();
      expect(router.state.uri.path, first.route);
    });

    testWidgets('no battery reading, no battery chip', (tester) async {
      setScreen(tester, const Size(1280, 480));
      await TestApp().pump(tester);
      expect(find.byIcon(Icons.bolt_rounded), findsNothing);
      expect(find.text('Favourites'), findsOneWidget);
    });
  });

  group('phone (mockup 26)', () {
    testWidgets('greeting and clock, hero card, a large Where-to card, then media', (tester) async {
      setScreen(tester, const Size(390, 844));
      final app = liveDataApp();
      final router = await app.pump(tester);
      await drive(tester, app);

      expect(find.text(greetingFor(DateTime.now())), findsOneWidget, reason: 'no date on phones');
      final hero = tester.getRect(find.byType(HeroPanel));
      final whereTo = tester.getRect(find.byType(WhereToCard));
      final media = tester.getRect(find.byType(HomeMediaPanel));
      expect(hero.bottom, lessThan(whereTo.top));
      expect(whereTo.bottom, lessThan(media.top));
      // It fills the space left: much taller than a 56 dp bar.
      expect(whereTo.height, greaterThan(120));
      expect(media.bottom, lessThanOrEqualTo(844 - LauncherBottomBar.height));
      expect(find.byType(DestinationBar), findsNothing, reason: 'no Home/Work buttons');

      // Speed at the left; heading over trip · drive time at the right.
      expect(find.text('90'), findsOneWidget);
      expect(find.text('E 90°'), findsOneWidget);
      expect(tester.getCenter(find.text('E 90°')).dx, greaterThan(hero.center.dx));
      expect(find.textContaining(' · '), findsWidgets);

      await tester.tap(find.byType(WhereToCard));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.navigation.path);
    });

    testWidgets('without a fix the trip lines say —, never invented zeros', (tester) async {
      setScreen(tester, const Size(390, 844));
      await TestApp().pump(tester);
      final lines = find.descendant(of: find.byType(HeroTripLine), matching: find.text('—'));
      expect(lines, findsNWidgets(2));
      expect(find.byKey(SpeedBlock.missingKey), findsOneWidget);
    });

    testWidgets('small phone at 1.3x: Where-to keeps its touch height and the page scrolls', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      setScreen(tester, const Size(375, 667));
      await liveDataApp().pump(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(WhereToCard)).height,
        greaterThanOrEqualTo(AppSpacing.minTouchTarget),
      );
    });

    testWidgets('the tiles follow below the fold', (tester) async {
      setScreen(tester, const Size(390, 844));
      await liveDataApp().pump(tester);
      await tester.scrollUntilVisible(find.byType(TileArea), 200);
      expect(find.byType(TileArea), findsOneWidget);
    });
  });

  group('renders without overflow', () {
    for (final MapEntry(key: name, value: size) in screens.entries) {
      testWidgets('$name · waiting for data, location denied', (tester) async {
        setScreen(tester, size);
        await TestApp(location: LocationAvailability.denied).pump(tester);
        expect(find.byType(HomeDashboardPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('$name · every tile at every size, live data', (tester) async {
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

      testWidgets('$name · edit mode', (tester) async {
        setScreen(tester, size);
        await liveDataApp().pump(tester);
        dashboardCubit(tester).setEditing(editing: true);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('light theme, imperial units, 12-hour clock', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp(
        stored: const AppSettings(
          theme: ThemePreferences(dayNight: DayNightMode.alwaysDay),
          dashboard: DashboardPreferences(use24HourClock: false),
          general: GeneralSettings(units: UnitSystem.imperial),
        ),
      );
      await app.pump(tester);
      await drive(tester, app);
      expect(find.text('56'), findsOneWidget); // 25 m/s in mph
      expect(find.text('MPH'), findsOneWidget);
      expect(find.textContaining('85°'), findsWidgets); // 29.4 °C in °F
      expect(tester.takeException(), isNull);
    });

    for (final size in const [Size(1024, 600), Size(1280, 480), Size(390, 844)]) {
      testWidgets('large text (1.3x) at $size', (tester) async {
        setScreen(tester, size);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final app = liveDataApp();
        await app.pump(tester);
        await drive(tester, app);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('real data only', () {
    testWidgets('speed, heading, trip, weather, battery and media appear once data flows', (
      tester,
    ) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);

      // Before a fix: no number, and the reason.
      expect(find.text('—'), findsWidgets);
      expect(find.text('No GPS fix · Check status ›'), findsOneWidget);
      expect(find.text('90'), findsNothing);

      await drive(tester, app);
      expect(find.text('90'), findsOneWidget); // 25 m/s = 90 km/h
      expect(find.text('KM/H'), findsOneWidget);
      expect(find.text('E'), findsOneWidget); // heading: cardinal only (mockup 02)
      expect(find.text('0.0 km'), findsOneWidget); // first fix adds no distance
      // No driving time yet: "—", as on Atlas and Cockpit (DashboardFormat.tripTime).
      expect(find.text('0 min'), findsNothing);
      expect(
        find.descendant(of: find.byType(HeroTripStats), matching: find.text('—')),
        findsOneWidget,
      );
      expect(find.text('31°'), findsOneWidget); // today's high
      expect(find.text('/ 24°'), findsOneWidget); // and low
      expect(find.text('Now 29° · Partly cloudy'), findsOneWidget);
      expect(find.text('Midnight Drive (Extended Mix)'), findsOneWidget);
      expect(find.text('No GPS fix · Check status ›'), findsNothing);
      expect(app.weatherRepository.requests, hasLength(1));
    });

    testWidgets('no demo badge without demo data', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);
      await drive(tester, app);
      expect(find.text('DEMO DATA'), findsNothing);
    });

    testWidgets('denied location explains itself and asks again on tap', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = TestApp(location: LocationAvailability.denied);
      await app.pump(tester);
      final requestsAtStart = app.locationRepository.requestCount;

      // The hero's speed chip and the map both say why and how to fix it.
      final inHero = find.descendant(
        of: find.byType(HeroPanel),
        matching: find.text('Tap to allow location'),
      );
      expect(inHero, findsOneWidget);
      expect(
        find.descendant(of: find.byType(MapCard), matching: find.text('Tap to allow location')),
        findsOneWidget,
      );
      expect(find.text('Weather needs location'), findsOneWidget);
      await tester.tap(inHero);
      await tester.pumpAndSettle();
      expect(app.locationRepository.requestCount, requestsAtStart + 1);
    });

    testWidgets('the vehicle is labelled as a generic illustration', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp().pump(tester);
      expect(find.text('Not set up'), findsOneWidget);
      expect(find.textContaining('GENERIC ILLUSTRATION'), findsOneWidget);
      await tester.tap(find.text('Not set up'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.vehicle.path);
    });

    testWidgets('saved destinations say they are not set and show no ETA', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await TestApp().pump(tester);
      expect(find.text('Not set'), findsNWidgets(2));
      // No ETA anywhere in the destination bar.
      expect(
        find.descendant(of: find.byType(DestinationBar), matching: find.textContaining('min')),
        findsNothing,
      );
    });
    testWidgets('a saved Home is a real chip: a tap hands the address to the maps app', (
      tester,
    ) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp(
        places: FakePlacesRepository({
          PlaceSlot.home: const SavedPlace(PlaceSlot.home, 'Galle Face Green, Colombo'),
        }),
      ).pump(tester);
      final bar = find.byType(DestinationBar);
      // Mockup 02: "Home" alone once set; Work still says it is not set.
      expect(find.descendant(of: bar, matching: find.text('Not set')), findsOneWidget);
      await tester.tap(find.descendant(of: bar, matching: find.text('Home')));
      await tester.pumpAndSettle();
      final launcher = getIt<MapsLauncher>() as FakeMapsLauncher;
      expect(launcher.calls, ['navigateTo Galle Face Green, Colombo googleMaps']);
      // A place not set opens Settings › Places, never a blank route.
      await tester.tap(find.descendant(of: bar, matching: find.text('Work')));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, SettingsGroup.places.path);
      expect(launcher.calls, hasLength(1));
    });
  });

  group('hero (mockups 02 and 05)', () {
    testWidgets('wide home shows status bar above hero', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await liveDataApp().pump(tester);
      final bar = tester.getRect(find.byType(LauncherStatusBar));
      final hero = tester.getRect(find.byType(HeroPanel));
      expect(bar.bottom, lessThanOrEqualTo(hero.top));
      // The greeting, date and weather left the hero for the status bar
      // and the right column.
      expect(
        find.descendant(of: find.byType(HeroPanel), matching: find.byType(HeroHeader)),
        findsNothing,
      );
      expect(find.textContaining(RegExp('^Good (morning|afternoon|evening)')), findsNothing);
    });

    testWidgets('hero top row shows speed, trip, driving and heading', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);
      await drive(tester, app);
      final hero = find.byType(HeroPanel);
      Finder inHero(String text) => find.descendant(of: hero, matching: find.text(text));
      for (final text in ['SPEED · GPS', '90', 'KM/H', 'TRIP', 'DRIVING', 'HEADING', 'E']) {
        expect(inHero(text), findsOneWidget, reason: text);
      }
      // Speed on the left, the trip computer on the right, both above the car.
      final car = tester.getRect(find.byType(VehicleStage));
      expect(tester.getCenter(inHero('90')).dx, lessThan(tester.getCenter(hero).dx));
      for (final label in ['TRIP', 'DRIVING', 'HEADING']) {
        expect(tester.getCenter(inHero(label)).dx, greaterThan(tester.getCenter(hero).dx));
        expect(tester.getRect(inHero(label)).bottom, lessThanOrEqualTo(car.top + 1));
      }
      expect(tester.getRect(inHero('90')).top, lessThan(car.top));
      // "Where to?" sits under the car.
      expect(tester.getRect(find.byType(DestinationBar)).top, greaterThanOrEqualTo(car.bottom));
      // The car is the star: most of the hero's width (mockup 02: ~575 of 765 px).
      expect(car.width, greaterThan(tester.getRect(hero).width * 0.7));
    });

    testWidgets('no fix shows dash and check-status chip that opens status', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp().pump(tester);
      final stats = find.byType(HeroTripStats);
      // Mockup 05: a 120 px muted bar for the speed, 26 px bars for Trip and
      // Heading, and no plausible-looking number.
      final speedBar = find.descendant(
        of: find.byType(SpeedBlock),
        matching: find.byKey(SpeedBlock.missingKey),
      );
      expect(speedBar, findsOneWidget);
      expect(tester.getSize(speedBar).width, closeTo(120, 1));
      expect(find.bySemanticsLabel(RegExp('^Speed unavailable')), findsOneWidget);
      final tripBars = find.descendant(of: stats, matching: find.byKey(HeroTripStats.missingKey));
      expect(tripBars, findsNWidgets(2));
      for (final bar in tripBars.evaluate()) {
        expect((bar.renderObject! as RenderBox).size.width, closeTo(26, 0.5));
      }
      expect(find.descendant(of: stats, matching: find.text('TRIP')), findsOneWidget);
      expect(find.descendant(of: stats, matching: find.text('HEADING')), findsOneWidget);
      expect(find.descendant(of: stats, matching: find.text('DRIVING')), findsNothing);
      // The chip's tap target is touch-sized.
      final chip = find.ancestor(
        of: find.text('No GPS fix · Check status ›'),
        matching: find.byKey(SpeedBlock.statusChipKey),
      );
      expect(tester.getSize(chip).height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      await tester.tap(find.text('No GPS fix · Check status ›'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.connectivity.path);
    });

    testWidgets('hero labels are muted like the mockup', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);
      await drive(tester, app);
      final scheme = Theme.of(tester.element(find.byType(HeroPanel))).colorScheme;
      for (final label in ['SPEED · GPS', 'TRIP', 'DRIVING', 'HEADING']) {
        final text = tester.widget<Text>(
          find.descendant(of: find.byType(HeroPanel), matching: find.text(label)),
        );
        expect(text.style?.color, scheme.onSurfaceVariant, reason: label);
        expect(text.style?.fontWeight, FontWeight.w400, reason: label);
        expect(text.style?.letterSpacing, greaterThanOrEqualTo(1.7), reason: label);
      }
    });

    testWidgets('the car sits in the mockup\'s 3:1 box above "Where to?"', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await TestApp(vehicleProfiles: FakeVehicleProfileRepository(aqua)).pump(tester);
      // Mockup 02: `.car` is 3:1, 10 px wider than the hero's content on
      // each side, 6 px above the search bar: (116, 374)–(851, 619).
      final car = tester.getRect(find.byType(VehicleStage));
      final search = tester.getRect(find.byType(DestinationBar));
      expect(car.left, closeTo(116, 4));
      expect(car.right, closeTo(851, 4)); // mockup frame is 2 px narrower
      expect(car.height, closeTo(car.width / 3, 1));
      // Lifted 4 % so the photo sits where the mockup's contained image does.
      expect(car.bottom, closeTo(search.top - 6 - car.height * 0.04, 1));
      expect(search.top, closeTo(625, 4));
    });

    testWidgets('an empty media panel is shorter, as in mockup 05', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await TestApp().pump(tester);
      final empty = tester.getRect(find.byType(HomeMediaPanel));
      expect(empty.top, closeTo(80, 1));
      expect(empty.bottom, closeTo(273, 2));
      await getIt.reset();
      await liveDataApp().pump(tester);
      expect(tester.getRect(find.byType(HomeMediaPanel)).height, closeTo(225, 2));
    });

    testWidgets('right column is media, weather, then the real map card', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);
      expect(find.byType(TileArea), findsNothing);
      final media = tester.getRect(find.byType(HomeMediaPanel));
      final weather = tester.getRect(find.byType(HomeWeatherCard));
      final map = tester.getRect(find.byType(MapCard));
      expect(media.bottom, lessThan(weather.top));
      expect(weather.bottom, lessThan(map.top));
      expect(media.left, weather.left);
      expect(map.left, weather.left);
      // No fix yet: no map, and the reason.
      Finder inMap(String text) =>
          find.descendant(of: find.byType(MapCard), matching: find.text(text));
      expect(inMap('No location yet'), findsOneWidget);
      expect(inMap('Searching for GPS…'), findsOneWidget);
    });

    testWidgets('with a fix the hero map shows the area and hands off to maps', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);
      await drive(tester, app);
      // Mockup 02: the map with the chip and the OpenStreetMap credit.
      Finder inMap(String text) =>
          find.descendant(of: find.byType(MapCard), matching: find.text(text));
      expect(inMap('No location yet'), findsNothing);
      expect(inMap('Your area · tap for Maps'), findsOneWidget);
      expect(inMap('© OpenStreetMap contributors'), findsOneWidget);
      await tester.tap(find.byType(MapCard));
      await tester.pumpAndSettle();
      final launcher = getIt<MapsLauncher>() as FakeMapsLauncher;
      expect(launcher.calls, hasLength(1));
      expect(launcher.calls.single, startsWith('showLocation'));
    });

    testWidgets('weather offline says paused with the last update', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);
      await drive(tester, app);
      app.weatherRepository.result = const Failed(
        NetworkFailure(NetworkFailureReason.noConnection),
      );
      await tester.element(find.byType(HomeDashboardView)).read<WeatherCubit>().refresh();
      await tester.pumpAndSettle();
      expect(find.text('Weather paused'), findsOneWidget);
      expect(find.text('No internet · last update 10:00, 29°'), findsOneWidget);
      expect(find.text('31°'), findsNothing);
    });

    testWidgets('weather offline with nothing fetched yet offers a retry', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = TestApp(
        weather: FakeWeatherRepository(
          result: const Failed(NetworkFailure(NetworkFailureReason.noConnection)),
        ),
      );
      await app.pump(tester);
      await drive(tester, app);
      expect(find.text('Weather paused'), findsOneWidget);
      expect(find.text('No internet · tap to retry'), findsOneWidget);
      await tester.tap(find.text('Weather paused'));
      await tester.pumpAndSettle();
      expect(app.weatherRepository.requests, hasLength(2));
    });

    for (final (name, stored) in [
      ('night', const AppSettings()),
      ('daylight', const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysDay))),
    ]) {
      for (final size in const [
        Size(1280, 720),
        Size(1024, 600),
        Size(1280, 480),
        Size(853, 480),
        Size(390, 844),
      ]) {
        testWidgets('nothing available fits $size at 1.3x text, $name', (tester) async {
          setScreen(tester, size);
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final app = TestApp(
            stored: stored,
            weather: FakeWeatherRepository(
              result: const Failed(NetworkFailure(NetworkFailureReason.noConnection)),
            ),
          );
          await app.pump(tester);
          expect(find.text('Nothing playing'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('media panel', () {
    testWidgets('controls reach the media session', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final media = FakeMediaSessionRepository(samplePlaying);
      await TestApp(media: media).pump(tester);
      await tester.tap(find.byTooltip('Pause'));
      await tester.tap(find.byTooltip('Next'));
      expect(media.commands.map((c) => c.$2), [MediaCommand.pause, MediaCommand.next]);
      expect(media.commands.first.$1, sampleSession.id);
    });

    testWidgets('nothing playing hides transport controls', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = TestApp();
      await app.pump(tester);
      expect(find.text('MEDIA'), findsOneWidget);
      expect(find.text('Nothing playing'), findsOneWidget);
      expect(find.text('No controls until a player is active.'), findsOneWidget);
      for (final control in ['Play', 'Pause', 'Next', 'Previous', 'Volume']) {
        expect(find.byTooltip(control), findsNothing, reason: control);
      }
      // Offers the preferred (here: first installed) player.
      await tester.tap(find.text('Open Spotify'));
      await tester.pumpAndSettle();
      expect(app.appsRepository.launched, [MediaCatalog.spotify]);
    });

    testWidgets('nothing playing without a player app offers Media', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp(
        apps: FakeMediaAppsRepository(inventory: MediaAppInventory.empty),
      ).pump(tester);
      await tester.tap(find.text('Open Media'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.media.path);
    });

    // The empty state's body wraps to two lines with real fonts (macOS check,
    // Task 11); the action pill must never be clipped by the panel.
    for (final (access, action) in const [
      (MediaAccess.unsupported, 'Open Media'),
      (MediaAccess.needsPermission, 'Allow access'),
      (MediaAccess.granted, 'Open Spotify'),
    ]) {
      for (final size in const [Size(1280, 720), Size(1024, 600)]) {
        testWidgets('${access.name} action is never clipped at $size', (tester) async {
          setScreen(tester, size);
          await TestApp(
            media: FakeMediaSessionRepository(MediaSessionsSnapshot(access: access)),
          ).pump(tester);
          final button = find.widgetWithText(FilledButton, action);
          expect(button, findsOneWidget);
          final viewport = find
              .ancestor(of: button, matching: find.byType(SingleChildScrollView))
              .first;
          expect(
            tester.getRect(button).bottom,
            lessThanOrEqualTo(tester.getRect(viewport).bottom + 0.5),
            reason: 'the pill is cut off by the panel',
          );
        });
      }
    }

    testWidgets('radio is labelled live radio', (tester) async {
      setScreen(tester, const Size(1280, 720));
      const radio = MediaSession(
        id: 'fm#1',
        packageName: 'com.caf.fmradio',
        appName: 'FM Radio',
        status: MediaPlaybackStatus.playing,
        title: 'City Wave FM',
        artist: '98.2 FM',
        controls: {MediaControl.pause, MediaControl.next, MediaControl.previous},
      );
      await TestApp(
        media: FakeMediaSessionRepository(
          const MediaSessionsSnapshot(access: MediaAccess.granted, sessions: [radio]),
        ),
      ).pump(tester);
      expect(find.text('LIVE RADIO'), findsOneWidget);
      expect(find.text('City Wave FM'), findsOneWidget);
      expect(find.byTooltip('Pause'), findsOneWidget);
    });

    testWidgets('without notification access it asks for it', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final media = FakeMediaSessionRepository(
        const MediaSessionsSnapshot(access: MediaAccess.needsPermission),
      );
      await TestApp(media: media).pump(tester);
      expect(find.text('Connect your music'), findsOneWidget);
      await tester.tap(find.text('Allow access'));
      await tester.pumpAndSettle();
      expect(media.accessRequests, 1);
    });
  });

  group('hero actions', () {
    testWidgets('tapping the clock toggles 12/24-hour and saves', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = TestApp();
      await app.pump(tester);
      expect(dashboardCubit(tester).state.use24HourClock, isTrue);

      // One clock on wide Home: the status bar's (mockup 02).
      expect(find.bySemanticsLabel(RegExp('^Clock')), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(RegExp('^Clock')));
      await tester.pumpAndSettle();
      expect(dashboardCubit(tester).state.use24HourClock, isFalse);
      verify(() => app.repository.saveDashboard(any())).called(1);
    });

    testWidgets('tapping the car opens the garage', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp(
        vehicleProfiles: FakeVehicleProfileRepository(aqua),
      ).pump(tester);
      // A saved car carries no caption on the wide hero (mockup 02).
      expect(find.textContaining('MY VEHICLE'), findsNothing);
      await tester.tap(find.byType(VehicleStage));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.vehicle.path);
    });

    testWidgets('the mic opens the voice assistant', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp().pump(tester);
      await tester.tap(find.byTooltip('Voice search'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.voiceAssistant.path);
    });

    testWidgets('"Where to?" opens the navigation module', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp().pump(tester);
      await tester.tap(find.text('Where to?'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.navigation.path);
    });

    testWidgets('the speed opens driving mode', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      final router = await app.pump(tester);
      await drive(tester, app);
      await tester.tap(find.text('90'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.drivingMode.path);
    });

    testWidgets('tapping the trip row asks, then resets the trip', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp();
      await app.pump(tester);
      await longTrip(tester, app);
      final telemetry = tester.element(find.byType(HomeDashboardView)).read<TelemetryCubit>();
      expect(telemetry.state.trip.distanceMeters, greaterThan(0));

      // Cancel keeps it.
      await tester.tap(find.byType(HeroTripStats));
      await tester.pumpAndSettle();
      expect(find.text('Reset trip?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(telemetry.state.trip.distanceMeters, greaterThan(0));

      await tester.tap(find.byType(HeroTripStats));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Reset trip?'), findsNothing);
      expect(telemetry.state.trip, const TripSummary());
      expect(
        find.descendant(of: find.byType(HeroTripStats), matching: find.text('0.0 km')),
        findsOneWidget,
      );
    });

    testWidgets('the trip row keeps a 56 dp target with a long trip at 1.3x text', (tester) async {
      setScreen(tester, const Size(1024, 600));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = liveDataApp();
      await app.pump(tester);
      await longTrip(tester, app);
      final stats = find.byType(HeroTripStats);
      expect(find.descendant(of: stats, matching: find.text('1:20')), findsOneWidget);
      expect(find.descendant(of: stats, matching: find.text('144 km')), findsOneWidget);
      final target = find.descendant(of: stats, matching: find.byType(InkWell));
      expect(tester.getSize(target).height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(tester.takeException(), isNull);
    });
  });

  // 800×480 by-eye check (Task 11): the short-unit stats row ran its
  // values together ("0.0 km0 min").
  for (final size in const [Size(800, 480), Size(1280, 480)]) {
    testWidgets('short-unit stats keep a gap between values at $size', (tester) async {
      setScreen(tester, size);
      final app = liveDataApp();
      await app.pump(tester);
      await longTrip(tester, app);
      final block = find.byType(SpeedBlock);
      final values = [
        find.descendant(of: block, matching: find.textContaining('°')),
        find.descendant(of: block, matching: find.text('144 km')),
        find.descendant(of: block, matching: find.text('1:20')),
      ];
      for (final value in values) {
        expect(value, findsOneWidget);
      }
      for (var i = 0; i < values.length - 1; i++) {
        final gap = tester.getRect(values[i + 1]).left - tester.getRect(values[i]).right;
        expect(gap, greaterThanOrEqualTo(AppSpacing.sm), reason: 'gap after value $i');
      }
    });
  }

  group('navigation', () {
    testWidgets('rail opens modules and settings', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp().pump(tester);
      await tester.tap(find.descendant(of: find.byType(LauncherRail), matching: find.text('Apps')));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.apps.path);

      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: find.byType(LauncherRail), matching: find.text('Settings')),
      );
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.settings);
    });

    testWidgets('rail has the 7 fixed entries in order', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await TestApp().pump(tester);
      final rail = find.byType(LauncherRail);
      final labels = [
        for (final entry in RailEntry.values)
          tester.getTopLeft(find.descendant(of: rail, matching: find.text(entry.label))).dy,
      ];
      expect(RailEntry.values.map((e) => e.label), [
        'Home',
        'Maps',
        'Music',
        'Phone',
        'Radio',
        'Apps',
        'Settings',
      ]);
      expect(labels, [...labels]..sort());
      expect(tester.widget<LauncherRail>(rail).selected, RailEntry.home);
    });

    testWidgets('rail entries open their routes', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await TestApp().pump(tester);
      for (final (entry, path) in [
        (RailEntry.maps, FeatureDestination.navigation.path),
        (RailEntry.music, FeatureDestination.media.path),
        (RailEntry.phone, FeatureDestination.phone.path),
        (RailEntry.radio, FeatureDestination.radio.path),
        (RailEntry.apps, FeatureDestination.apps.path),
        (RailEntry.settings, AppRoutes.settings),
      ]) {
        await tester.tap(
          find.descendant(of: find.byType(LauncherRail), matching: find.text(entry.label)),
        );
        await tester.pumpAndSettle();
        expect(router.state.uri.path, path, reason: entry.name);
        router.go(AppRoutes.home);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('rail fits 800x480 with 7 items', (tester) async {
      setScreen(tester, const Size(800, 480));
      await liveDataApp().pump(tester);
      final items = find.descendant(
        of: find.byType(LauncherRail),
        matching: find.byKey(const ValueKey('rail-item')),
      );
      expect(items, findsNWidgets(7));
      for (final element in items.evaluate()) {
        final box = element.renderObject! as RenderBox;
        expect(box.size.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
        expect(box.size.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      }
      // Every item is on screen without scrolling.
      final bottom = tester.getBottomLeft(items.last).dy;
      expect(bottom, lessThanOrEqualTo(480));
      final scrollState = tester.state<ScrollableState>(
        find.descendant(of: find.byType(LauncherRail), matching: find.byType(Scrollable)),
      );
      expect(scrollState.position.maxScrollExtent, 0);
      for (final entry in RailEntry.values) {
        expect(find.byTooltip(entry.label), findsOneWidget, reason: entry.name);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('bottom bar has 5 entries on phones', (tester) async {
      setScreen(tester, const Size(390, 844));
      final router = await TestApp().pump(tester);
      final bar = find.byType(LauncherBottomBar);
      expect(LauncherBottomBar.entries, [
        RailEntry.home,
        RailEntry.maps,
        RailEntry.music,
        RailEntry.apps,
        RailEntry.settings,
      ]);
      final items = find.descendant(of: bar, matching: find.byKey(const ValueKey('bar-item')));
      expect(items, findsNWidgets(5));
      for (final element in items.evaluate()) {
        final box = element.renderObject! as RenderBox;
        expect(box.size.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      }
      await tester.tap(find.descendant(of: bar, matching: find.byTooltip('Maps')));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.navigation.path);
    });
  });

  group('customization', () {
    // Wide Home has no tile area (mockup 02); tablets in portrait keep it.
    const tablet = Size(820, 1180);

    Future<TestApp> editing(WidgetTester tester) async {
      setScreen(tester, tablet);
      final app = TestApp();
      await app.pump(tester);
      await tester.tap(find.byTooltip('Customize dashboard'));
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('layouts saved before the hero keep only tile widgets', (tester) async {
      setScreen(tester, tablet);
      await TestApp(
        stored: const AppSettings(
          dashboard: DashboardPreferences(
            layout: [
              DashboardWidgetPlacement(
                kind: DashboardWidgetKind.speedometer,
                size: DashboardWidgetSize.large,
              ),
              DashboardWidgetPlacement(kind: DashboardWidgetKind.weather),
              DashboardWidgetPlacement(kind: DashboardWidgetKind.compass),
            ],
          ),
        ),
      ).pump(tester);
      expect(dashboardCubit(tester).state.placements, const [
        DashboardWidgetPlacement(kind: DashboardWidgetKind.weather),
      ]);
      expect(find.byType(DashboardTile), findsOneWidget);
    });

    testWidgets('long-pressing a tile enters edit mode', (tester) async {
      setScreen(tester, tablet);
      await TestApp().pump(tester);
      await tester.longPress(find.byType(WeatherCard));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
      expect(dashboardCubit(tester).state.editing, isTrue);
    });

    testWidgets('remove a tile, then add it back from the sheet', (tester) async {
      final app = await editing(tester);

      await tester.tap(find.byTooltip('Remove Weather'));
      await tester.pumpAndSettle();
      expect(find.byType(WeatherCard), findsNothing);
      verify(() => app.repository.saveDashboard(any())).called(1);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      // Only tile kinds are offered.
      expect(find.text('Speedometer'), findsNothing);
      await tester.tap(find.text('Weather'));
      await tester.pumpAndSettle();
      expect(find.byType(WeatherCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('resize cycles the tile size', (tester) async {
      await editing(tester);
      final before = displayed(tester).firstWhere((p) => p.kind == DashboardWidgetKind.weather);
      await tester.tap(find.byTooltip(RegExp('^Resize to')).at(1)); // weather is second
      await tester.pumpAndSettle();
      final after = displayed(tester).firstWhere((p) => p.kind == DashboardWidgetKind.weather);
      expect(after.size, DashboardCatalog.nextSize(DashboardWidgetKind.weather, before.size));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dragging a tile onto another moves it there', (tester) async {
      await editing(tester);
      final kinds = displayed(tester).map((p) => p.kind).toList();
      Rect tileOf(String label) => tester.getRect(
        find.ancestor(of: find.byTooltip('Remove $label'), matching: find.byType(DashboardTile)),
      );
      final from = tileOf('Battery');
      final to = tileOf('Favorites');

      final gesture = await tester.startGesture(from.topCenter + const Offset(0, 14));
      await tester.pump(const Duration(milliseconds: 400)); // long-press delay
      await gesture.moveTo(to.topCenter + const Offset(0, 14));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      final reordered = displayed(tester).map((p) => p.kind).toList();
      expect(
        reordered.indexOf(DashboardWidgetKind.battery),
        kinds.indexOf(DashboardWidgetKind.favorites),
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
      await tester.tap(find.byTooltip('Remove Weather'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('Reset dashboard?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
      await tester.pumpAndSettle();

      expect(dashboardCubit(tester).state.isDefaultLayout, isTrue);
      expect(displayed(tester), DashboardCatalog.defaultLayout);
    });

    testWidgets('system back leaves edit mode instead of the launcher', (tester) async {
      await editing(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(dashboardCubit(tester).state.editing, isFalse);
      expect(find.byType(HomeDashboardPage), findsOneWidget);
    });

    testWidgets('an empty tile area offers to add a widget', (tester) async {
      setScreen(tester, tablet);
      await TestApp(
        stored: const AppSettings(dashboard: DashboardPreferences(layout: [])),
      ).pump(tester);
      expect(find.text('Your dashboard is empty'), findsOneWidget);
      await tester.tap(find.text('Add widget'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Battery'));
      await tester.pumpAndSettle();
      expect(dashboardCubit(tester).state.placements, hasLength(1));
    });

    testWidgets('short head units customize through the Edit chip', (tester) async {
      setScreen(tester, const Size(1280, 480));
      final app = liveDataApp();
      await app.pump(tester);
      expect(find.text('82%'), findsOneWidget);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show battery'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.text('82%'), findsNothing);
      expect(
        dashboardCubit(tester).state.placements.map((p) => p.kind),
        isNot(contains(DashboardWidgetKind.battery)),
      );
      verify(() => app.repository.saveDashboard(any())).called(1);
    });
  });

  group('home styles (mockups 03, 04, 25)', () {
    AppSettings styled(HomeStyle style, {ThemePreferences theme = const ThemePreferences()}) =>
        AppSettings(
          theme: theme,
          dashboard: DashboardPreferences(homeStyle: style),
        );

    testWidgets('atlas wide shows quick places, map and media', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp(stored: styled(HomeStyle.atlas));
      await app.pump(tester);
      await drive(tester, app);
      expect(find.byType(AtlasContent), findsOneWidget);
      expect(find.byType(HeroPanel), findsNothing);
      expect(find.byType(QuickPlaces), findsOneWidget);
      expect(find.byType(MapCard), findsOneWidget);
      expect(find.byType(HomeMediaPanel), findsOneWidget);
      // The shared shell stays: status bar on top, rail on the left.
      expect(find.byType(LauncherRail), findsOneWidget);
      final bar = tester.getRect(find.byType(LauncherStatusBar));
      final content = tester.getRect(find.byType(AtlasContent));
      expect(content.top, greaterThanOrEqualTo(bar.bottom));
      expect(content.left, greaterThanOrEqualTo(tester.getRect(find.byType(LauncherRail)).right));
      // Mockup 03: the map in the middle, media on the right.
      final map = tester.getRect(find.byType(MapCard));
      final media = tester.getRect(find.byType(HomeMediaPanel));
      expect(tester.getRect(find.byType(QuickPlaces)).right, lessThan(map.left));
      expect(media.left, greaterThan(map.right));
      // The mic in "Where to?" opens the voice assistant, as in Hero.
      expect(find.byTooltip('Voice search'), findsOneWidget);
    });

    testWidgets('atlas media is the tall banner variant', (tester) async {
      setScreen(tester, const Size(1280, 720));
      await liveDataApp(stored: styled(HomeStyle.atlas)).pump(tester);
      final panel = find.byType(HomeMediaPanel);
      expect(tester.widget<HomeMediaPanel>(panel).banner, isTrue);
      final art = find.descendant(of: panel, matching: find.byKey(HomeMediaPanel.bannerArtKey));
      expect(art, findsOneWidget);
      // Mockup 03: wide art (about 296 × 150) above a left-aligned title.
      final artRect = tester.getRect(art);
      expect(artRect.width / artRect.height, greaterThan(1.6));
      final title = tester.getRect(
        find.descendant(of: panel, matching: find.text('Midnight Drive (Extended Mix)')),
      );
      expect(title.top, greaterThan(artRect.bottom));
      expect(title.left, closeTo(artRect.left, 1));
      // Progress without time labels.
      expect(find.descendant(of: panel, matching: find.text('1:20')), findsNothing);
    });

    testWidgets('cockpit wide shows gauge, car and now-playing strip', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp(stored: styled(HomeStyle.cockpit));
      await app.pump(tester);
      await drive(tester, app);
      expect(find.byType(CockpitContent), findsOneWidget);
      expect(find.byType(HeroPanel), findsNothing);
      final gauge = tester.getRect(find.byType(TelemetrySpeedGauge));
      final car = tester.getRect(find.byType(VehiclePreview));
      final strip = tester.getRect(find.byType(CockpitNowPlayingStrip));
      expect(gauge.right, lessThan(car.left));
      expect(strip.top, greaterThan(gauge.bottom));
      expect(strip.top, greaterThan(car.bottom));
      expect(find.text('90'), findsOneWidget);
      expect(find.byType(LauncherRail), findsOneWidget);
      expect(find.byType(LauncherStatusBar), findsOneWidget);
    });

    testWidgets('cockpit has no tile area', (tester) async {
      for (final size in const [Size(1280, 720), Size(1280, 480)]) {
        await getIt.reset();
        setScreen(tester, size);
        await liveDataApp(stored: styled(HomeStyle.cockpit)).pump(tester);
        expect(find.byType(CockpitContent), findsOneWidget, reason: '$size');
        expect(find.byType(TileArea), findsNothing, reason: '$size');
        expect(find.byType(TileChipStrip), findsNothing, reason: '$size');
      }
    });

    testWidgets('portrait shows hero even when atlas is stored', (tester) async {
      for (final size in const [Size(390, 844), Size(820, 1180)]) {
        await getIt.reset();
        setScreen(tester, size);
        await liveDataApp(stored: styled(HomeStyle.atlas)).pump(tester);
        expect(find.byType(HeroPanel), findsOneWidget, reason: '$size');
        expect(find.byType(AtlasContent), findsNothing, reason: '$size');
        // The stored choice is kept for landscape.
        expect(dashboardCubit(tester).state.homeStyle, HomeStyle.atlas);
      }
    });

    testWidgets('atlas short landscape shows speed in the top strip', (tester) async {
      setScreen(tester, const Size(1280, 480));
      final app = liveDataApp(stored: styled(HomeStyle.atlas));
      final router = await app.pump(tester);
      // Mockup 25's strip (no status bar) carries the speed.
      expect(find.byType(LauncherStatusBar), findsNothing);
      final strip = find.byType(HomeTopStrip);
      // No fix yet: a muted dash, never a number.
      final waiting = find.descendant(
        of: strip,
        matching: find.bySemanticsLabel(RegExp('^Speed unavailable')),
      );
      expect(waiting, findsOneWidget);
      expect(find.descendant(of: waiting, matching: find.text('—')), findsOneWidget);
      await drive(tester, app);
      expect(find.byType(AtlasContent), findsOneWidget);
      expect(find.descendant(of: strip, matching: find.text('90')), findsOneWidget);
      // Only the strip shows the speed, centred between the greeting and
      // the clock, which stays at the right.
      expect(find.text('90'), findsOneWidget);
      final speed = find.descendant(
        of: strip,
        matching: find.bySemanticsLabel(RegExp('^Speed 90')),
      );
      expect(speed, findsOneWidget);
      expect(tester.getSize(speed).height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      final clock = tester.getRect(find.byKey(HomeTopStrip.clockKey));
      final speedRect = tester.getRect(speed);
      final stripRect = tester.getRect(strip);
      expect(speedRect.right, lessThan(clock.left));
      expect(clock.right, closeTo(stripRect.right, 1));
      expect(speedRect.center.dx, closeTo(stripRect.center.dx, 1));
      await tester.tap(find.text('90'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, FeatureDestination.drivingMode.path);
    });

    testWidgets('atlas wide columns and banner match mockup 03 at 1280x720', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final app = liveDataApp(stored: styled(HomeStyle.atlas));
      await app.pump(tester);
      // Mockup 03: left card x 100–428, map 444–920, right column 936–1264.
      final map = tester.getRect(find.byType(MapCard));
      final media = tester.getRect(find.byType(HomeMediaPanel));
      final content = tester.getRect(find.byType(AtlasContent));
      expect(map.left - content.left - AtlasContent.gap, closeTo(328, 3));
      expect(map.width, closeTo(476, 4));
      expect(media.width, closeTo(328, 3));
      // The banner art is about 296 × 150.
      final art = tester.getRect(find.byKey(HomeMediaPanel.bannerArtKey));
      expect(art.width, closeTo(296, 3));
      expect(art.height, closeTo(150, 2));
    });

    testWidgets('atlas short landscape places stretch at most 1.5x and sit under the search', (
      tester,
    ) async {
      setScreen(tester, const Size(1280, 480));
      await liveDataApp(stored: styled(HomeStyle.atlas)).pump(tester);
      final places = find.byType(QuickPlaces);
      final tiles = find.descendant(of: places, matching: find.byType(InkWell));
      expect(tiles, findsNWidgets(4));
      final rects = [for (var i = 0; i < 4; i++) tester.getRect(tiles.at(i))];
      for (final r in rects) {
        expect(r.height, lessThanOrEqualTo(64 * 1.5 + 0.5));
        expect(r.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      }
      final box = tester.getRect(places);
      final top = rects.map((r) => r.top).reduce(math.min);
      final bottom = rects.map((r) => r.bottom).reduce(math.max);
      expect(top, closeTo(box.top, 0.5), reason: 'the grid starts under "Where to?"');
      expect(bottom, lessThanOrEqualTo(box.bottom), reason: 'any slack is at the bottom');
    });

    testWidgets('atlas short landscape top strip speed in imperial units', (tester) async {
      setScreen(tester, const Size(1280, 480));
      final app = liveDataApp(
        stored: const AppSettings(
          dashboard: DashboardPreferences(homeStyle: HomeStyle.atlas),
          general: GeneralSettings(units: UnitSystem.imperial),
        ),
      );
      await app.pump(tester);
      await drive(tester, app);
      final bar = find.byType(HomeTopStrip);
      expect(find.descendant(of: bar, matching: find.text('56')), findsOneWidget); // 25 m/s
      expect(find.descendant(of: bar, matching: find.text('mph')), findsOneWidget);
      expect(find.descendant(of: bar, matching: find.text('km/h')), findsNothing);
      expect(
        find.descendant(of: bar, matching: find.bySemanticsLabel(RegExp('^Speed 56 mph'))),
        findsOneWidget,
      );
    });

    testWidgets('atlas short landscape: map, places filling the column, media', (tester) async {
      setScreen(tester, const Size(1280, 480));
      await liveDataApp(stored: styled(HomeStyle.atlas)).pump(tester);
      final map = tester.getRect(find.byType(MapCard));
      final places = tester.getRect(find.byType(QuickPlaces));
      final media = tester.getRect(find.byType(HomeMediaPanel));
      expect(map.right, lessThan(places.left));
      expect(places.right, lessThan(media.left));
      // No speed card under the places (the top strip has the speed): the
      // grid runs down to the content's foot, level with the map.
      expect(places.bottom, closeTo(map.bottom, 1));
      expect(tester.widget<HomeMediaPanel>(find.byType(HomeMediaPanel)).banner, isFalse);
    });

    testWidgets('cockpit short landscape keeps the clock', (tester) async {
      setScreen(tester, const Size(1280, 480));
      await liveDataApp(stored: styled(HomeStyle.cockpit)).pump(tester);
      expect(find.byKey(HomeTopStrip.clockKey), findsOneWidget);
      // Cockpit's gauge has the speed: the strip does not repeat it.
      expect(
        find.descendant(
          of: find.byType(HomeTopStrip),
          matching: find.bySemanticsLabel(RegExp('^Speed')),
        ),
        findsNothing,
      );
    });

    testWidgets('changing the style in settings updates home', (tester) async {
      setScreen(tester, const Size(1280, 720));
      final router = await liveDataApp().pump(tester);
      expect(find.byType(HeroPanel), findsOneWidget);
      // The day/night pill opens Settings › Appearance over Home.
      await tester.tap(find.byKey(LauncherStatusBar.keyOf(StatusBarPill.dayNight)));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, SettingsGroup.appearance.path);
      await tester.tap(find.widgetWithText(LayoutStyleCard, HomeStyle.cockpit.label));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.home);
      expect(find.byType(CockpitContent), findsOneWidget);
      expect(find.byType(HeroPanel), findsNothing);
    });

    group('atlas and cockpit fit every screen', () {
      const themes = {
        'midnight': ThemePreferences(dayNight: DayNightMode.alwaysNight),
        'dark': ThemePreferences(mode: AppThemeMode.dark, dayNight: DayNightMode.alwaysNight),
        'light': ThemePreferences(dayNight: DayNightMode.alwaysDay),
      };
      for (final MapEntry(key: name, value: size) in mediaScreens.entries) {
        for (final style in const [HomeStyle.atlas, HomeStyle.cockpit]) {
          for (final MapEntry(key: mode, value: theme) in themes.entries) {
            testWidgets('$name · ${style.name} · $mode', (tester) async {
              setScreen(tester, size);
              final app = liveDataApp(stored: styled(style, theme: theme));
              await app.pump(tester);
              await drive(tester, app);
              final rail = HomeLayout.of(ScreenInfo(size: size)).usesRail;
              final content = style == HomeStyle.atlas ? AtlasContent : CockpitContent;
              expect(find.byType(content), rail ? findsOneWidget : findsNothing);
              expect(find.byType(HeroPanel), rail ? findsNothing : findsOneWidget);
              expect(tester.takeException(), isNull);
            });
          }
          testWidgets('$name · ${style.name} · nothing available at 1.3x text', (tester) async {
            setScreen(tester, size);
            tester.platformDispatcher.textScaleFactorTestValue = 1.3;
            addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
            final app = TestApp(
              stored: styled(style, theme: themes['light']!),
              location: LocationAvailability.denied,
              weather: FakeWeatherRepository(
                result: const Failed(NetworkFailure(NetworkFailureReason.noConnection)),
              ),
            );
            await app.pump(tester);
            expect(tester.takeException(), isNull);
          });
          testWidgets('$name · ${style.name} · live data at 1.3x text', (tester) async {
            setScreen(tester, size);
            tester.platformDispatcher.textScaleFactorTestValue = 1.3;
            addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
            final app = liveDataApp(stored: styled(style));
            await app.pump(tester);
            await drive(tester, app);
            expect(tester.takeException(), isNull);
          });
        }
      }
    });
  });

  testWidgets('initial route lands on the dashboard', (tester) async {
    final router = await TestApp().pump(tester);
    expect(router.state.uri.path, AppRoutes.home);
    expect(find.byType(HomeDashboardPage), findsOneWidget);
  });
}
