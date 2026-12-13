import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veltrix/app/theme/app_semantic_colors.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/app/theme/app_tokens.dart';
import 'package:veltrix/core/constants/app_constants.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/presentation/bloc/telemetry_cubit.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/atlas/map_card.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/atlas/quick_places.dart';
import 'package:veltrix/features/navigation/domain/maps_launcher.dart';
import 'package:veltrix/features/navigation/domain/nearby_kind.dart';
import 'package:veltrix/features/places/domain/entities/saved_place.dart';
import 'package:veltrix/features/places/presentation/bloc/places_cubit.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/general_settings_cubit.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/shared/models/maps_app.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/dashboard_fakes.dart';
import '../../helpers/map_fakes.dart';
import '../../helpers/mocks.dart';
import '../../helpers/places_fakes.dart';

class RecordingLauncher implements MapsLauncher {
  RecordingLauncher([this.result = MapsHandoff.opened]);

  MapsHandoff result;
  final calls = <String>[];

  @override
  Future<Set<MapsApp>> installed() async => {MapsApp.googleMaps, MapsApp.waze};

  @override
  Future<MapsHandoff> navigateTo(String address, {required MapsApp preferred}) async {
    calls.add('navigateTo $address ${preferred.name}');
    return result;
  }

  @override
  Future<MapsHandoff> searchNearby(NearbyKind kind, {required MapsApp preferred}) async {
    calls.add('searchNearby ${kind.name} ${preferred.name}');
    return result;
  }

  @override
  Future<MapsHandoff> showLocation(double lat, double lng, {required MapsApp preferred}) async {
    calls.add('showLocation $lat $lng ${preferred.name}');
    return result;
  }
}

final fix = LocationFix(
  latitude: 6.9271,
  longitude: 79.8612,
  timestamp: DateTime.utc(2026, 12, 12),
);

class Harness {
  Harness({
    LocationAvailability availability = LocationAvailability.available,
    Map<PlaceSlot, SavedPlace> places = const {},
    MapsApp mapsApp = MapsApp.googleMaps,
  }) : location = FakeLocationRepository(current: availability),
       placesRepository = FakePlacesRepository(places),
       general = GeneralSettingsCubit(MockSettingsRepository())
         ..apply(GeneralSettings(mapsApp: mapsApp)) {
    telemetry = TelemetryCubit(location, MockAppLogger());
    placesCubit = PlacesCubit(placesRepository);
  }

  final FakeLocationRepository location;
  final FakePlacesRepository placesRepository;
  final GeneralSettingsCubit general;
  late final TelemetryCubit telemetry;
  late final PlacesCubit placesCubit;
  final launcher = RecordingLauncher();
  String? lastRoute;

  Future<void> pump(
    WidgetTester tester,
    Widget Function(RecordingLauncher launcher) child, {
    Size size = const Size(400, 600),
    AppThemeMode mode = AppThemeMode.automotive,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Closed without awaiting: cancelling a stream subscription never
    // completes under the test's fake clock.
    addTearDown(() {
      unawaited(telemetry.close());
      unawaited(placesCubit.close());
      unawaited(general.close());
    });
    await telemetry.start();
    await placesCubit.start();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Padding(padding: const EdgeInsets.all(16), child: child(launcher)),
          ),
        ),
        GoRoute(
          path: SettingsGroup.places.path,
          builder: (_, _) => const Scaffold(body: Text('places settings page')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TelemetryCubit>.value(value: telemetry),
          BlocProvider<PlacesCubit>.value(value: placesCubit),
          BlocProvider<GeneralSettingsCubit>.value(value: general),
        ],
        child: MaterialApp.router(
          theme: AppTheme.build(mode: mode),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> giveFix(WidgetTester tester) async {
    location.emit(fix);
    await tester.pump();
    await tester.pump();
  }
}

Future<ui.Image> _tileImage(WidgetTester tester) async {
  final image = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 4, 4), ui.Paint());
    return recorder.endRecording().toImage(4, 4);
  });
  return image!;
}

void main() {
  tearDown(getIt.reset);

  group('MapCard', () {
    testWidgets('no fix shows no-location placeholder', (tester) async {
      final h = Harness();
      await h.pump(
        tester,
        (l) => MapCard(onOpenMaps: () {}, tileProvider: ThrowingTileProvider(), launcher: l),
      );
      expect(find.text('No location yet'), findsOneWidget);
      expect(find.byType(FlutterMap), findsNothing);
      expect(find.textContaining('OpenStreetMap'), findsNothing);
    });

    testWidgets('no permission says how to fix it and a tap asks', (tester) async {
      final h = Harness(availability: LocationAvailability.denied);
      await h.pump(tester, (l) => MapCard(onOpenMaps: () {}, tileProvider: ThrowingTileProvider()));
      expect(find.text('Tap to allow location'), findsOneWidget);
      final asked = h.location.requestCount;
      await tester.tap(find.text('No location yet'));
      await tester.pump();
      expect(h.location.requestCount, asked + 1);
    });

    testWidgets('no tiles shows needs-internet placeholder', (tester) async {
      final h = Harness();
      await h.pump(tester, (l) => MapCard(onOpenMaps: () {}, tileProvider: ThrowingTileProvider()));
      await h.giveFix(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      await tester.pump();
      expect(find.text('Map needs internet'), findsOneWidget);
      expect(find.byType(FlutterMap), findsNothing);
      expect(find.textContaining('OpenStreetMap'), findsNothing);
    });

    testWidgets('attribution is always visible when the map shows', (tester) async {
      final h = Harness();
      final provider = LoadedTileProvider(await _tileImage(tester));
      await h.pump(tester, (l) => MapCard(onOpenMaps: () {}, tileProvider: provider));
      await h.giveFix(tester);
      // While tiles load, and once they have.
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      expect(find.text('Your area · tap for Maps'), findsOneWidget);
      expect(find.text('Map needs internet'), findsNothing);
    });

    testWidgets('the map is centred on the fix at zoom 15 and takes no gestures', (tester) async {
      final h = Harness();
      final provider = LoadedTileProvider(await _tileImage(tester));
      await h.pump(tester, (l) => MapCard(onOpenMaps: () {}, tileProvider: provider));
      await h.giveFix(tester);
      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      expect(map.options.initialCenter.latitude, fix.latitude);
      expect(map.options.initialCenter.longitude, fix.longitude);
      expect(map.options.initialZoom, MapCard.zoom);
      expect(map.options.interactionOptions.flags, InteractiveFlag.none);
    });

    testWidgets('tapping the map opens maps at the current fix', (tester) async {
      final h = Harness(mapsApp: MapsApp.waze);
      final provider = LoadedTileProvider(await _tileImage(tester));
      var opened = 0;
      await h.pump(
        tester,
        (l) => MapCard(onOpenMaps: () => opened++, tileProvider: provider, launcher: l),
      );
      await h.giveFix(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(MapCard), matching: find.byType(InkWell)));
      await tester.pump();
      expect(h.launcher.calls, ['showLocation 6.9271 79.8612 waze']);
      expect(opened, 1);
    });

    testWidgets('the hand-off works without an onOpenMaps callback (Hero)', (tester) async {
      final h = Harness();
      final provider = LoadedTileProvider(await _tileImage(tester));
      await h.pump(tester, (l) => MapCard(tileProvider: provider, launcher: l));
      await h.giveFix(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(MapCard), matching: find.byType(InkWell)));
      await tester.pump();
      expect(h.launcher.calls, ['showLocation 6.9271 79.8612 googleMaps']);
    });

    testWidgets('a tap after the car moved opens maps at the live fix', (tester) async {
      final h = Harness();
      final provider = LoadedTileProvider(await _tileImage(tester));
      await h.pump(tester, (l) => MapCard(onOpenMaps: () {}, tileProvider: provider, launcher: l));
      await h.giveFix(tester);
      await tester.pumpAndSettle();
      h.location.emit(
        LocationFix(latitude: 6.95, longitude: 79.9, timestamp: DateTime.utc(2026, 12, 12, 1)),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.descendant(of: find.byType(MapCard), matching: find.byType(InkWell)));
      await tester.pump();
      expect(h.launcher.calls, ['showLocation 6.95 79.9 googleMaps']);
    });

    testWidgets('a card showing only two tiles that both fail says needs internet', (tester) async {
      final h = Harness();
      await h.pump(
        tester,
        (l) => SizedBox(
          width: 256,
          height: 256,
          child: MapCard(onOpenMaps: () {}, tileProvider: ThrowingTileProvider()),
        ),
        size: const Size(300, 300),
      );
      await h.giveFix(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      await tester.pump();
      expect(find.text('Map needs internet'), findsOneWidget);
    });

    testWidgets('tiles that fail after the map loaded say needs internet again', (tester) async {
      var clock = DateTime.utc(2026, 12, 12, 8);
      final h = Harness();
      final provider = SwitchableTileProvider(await _tileImage(tester));
      await h.pump(
        tester,
        (l) => MapCard(onOpenMaps: () {}, tileProvider: provider, now: () => clock),
      );
      await h.giveFix(tester);
      await tester.pumpAndSettle();
      expect(find.text('Map needs internet'), findsNothing);

      // Out of coverage: the car drives on to tiles that never come.
      provider.online = false;
      clock = clock.add(const Duration(seconds: 6));
      h.location.emit(
        LocationFix(latitude: 7.2, longitude: 80.2, timestamp: DateTime.utc(2026, 12, 12)),
      );
      await tester.pump();
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      await tester.pump();
      expect(find.text('Map needs internet'), findsOneWidget);
      expect(find.byType(FlutterMap), findsNothing);
    });

    testWidgets('tap to retry brings the map back centred on the live fix', (tester) async {
      final h = Harness();
      final provider = SwitchableTileProvider(await _tileImage(tester), online: false);
      await h.pump(tester, (l) => MapCard(onOpenMaps: () {}, tileProvider: provider));
      await h.giveFix(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      await tester.pump();
      expect(find.text('Map needs internet'), findsOneWidget);

      // The car moves while the placeholder shows; then the network is back.
      h.location.emit(
        LocationFix(latitude: 6.95, longitude: 79.9, timestamp: DateTime.utc(2026, 12, 12)),
      );
      await tester.pump();
      provider.online = true;
      await tester.tap(find.text('Map needs internet'));
      await tester.pumpAndSettle();

      expect(find.text('Map needs internet'), findsNothing);
      expect(find.byType(FlutterMap), findsOneWidget);
      final controller = MapController.maybeOf(tester.element(find.byType(MarkerLayer)))!;
      expect(controller.camera.center.latitude, closeTo(6.95, 1e-9));
      expect(controller.camera.center.longitude, closeTo(79.9, 1e-9));
    });

    testWidgets('a fix inside the follow window is applied when it ends', (tester) async {
      var clock = DateTime.utc(2026, 12, 12, 8);
      final h = Harness();
      final provider = LoadedTileProvider(await _tileImage(tester));
      await h.pump(
        tester,
        (l) => MapCard(onOpenMaps: () {}, tileProvider: provider, now: () => clock),
      );
      await h.giveFix(tester);
      await tester.pumpAndSettle();
      final controller = MapController.maybeOf(tester.element(find.byType(MarkerLayer)))!;
      clock = clock.add(const Duration(seconds: 2));
      h.location.emit(
        LocationFix(latitude: 6.95, longitude: 79.8612, timestamp: DateTime.utc(2026, 12, 12)),
      );
      await tester.pump();
      await tester.pump();
      expect(controller.camera.center.latitude, fix.latitude, reason: 'too soon');
      clock = clock.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      expect(controller.camera.center.latitude, 6.95);
    });

    testWidgets('a failed hand-off says so and does not report opened', (tester) async {
      final h = Harness();
      h.launcher.result = MapsHandoff.failed;
      final provider = LoadedTileProvider(await _tileImage(tester));
      var opened = 0;
      await h.pump(
        tester,
        (l) => MapCard(onOpenMaps: () => opened++, tileProvider: provider, launcher: l),
      );
      await h.giveFix(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(MapCard), matching: find.byType(InkWell)));
      await tester.pump();
      await tester.pump();
      expect(find.text("Couldn't open a maps app"), findsOneWidget);
      expect(opened, 0);
    });

    for (final mode in [AppThemeMode.automotive, AppThemeMode.light]) {
      testWidgets('${mode.name}: the tiles are styled, the dot is not', (tester) async {
        final provider = LoadedTileProvider(await _tileImage(tester));
        final h = Harness();
        await h.pump(
          tester,
          (l) => MapCard(onOpenMaps: () {}, tileProvider: provider),
          mode: mode,
        );
        await h.giveFix(tester);
        final filter = find.descendant(
          of: find.byType(FlutterMap),
          matching: find.byType(ColorFiltered),
        );
        // Two passes: the street mask, then the theme's ground and roads.
        expect(filter, findsNWidgets(2));
        expect(
          find.descendant(of: filter.first, matching: find.byType(TileLayer)),
          findsOneWidget,
          reason: 'the filter wraps the tile layer, not the dot',
        );
        expect(find.descendant(of: filter.first, matching: find.byType(MarkerLayer)), findsNothing);
      });
    }

    group('street styling', () {
      // Applies a colour matrix to a pixel, clamping as the engine does.
      List<int> pass(List<double> m, List<int> rgba) => [
        for (var row = 0; row < 4; row++)
          (m[row * 5] * rgba[0] +
                  m[row * 5 + 1] * rgba[1] +
                  m[row * 5 + 2] * rgba[2] +
                  m[row * 5 + 3] * rgba[3] +
                  m[row * 5 + 4])
              .clamp(0, 255)
              .round(),
      ];
      List<int> style(List<int> rgb, {required Color ground, required Color road}) => pass(
        MapCard.streetColours(ground: ground, road: road),
        pass(MapCard.streetMask, [...rgb, 255]),
      );
      List<int> argb(Color c) => [
        for (final v in [c.r, c.g, c.b, c.a]) (v * 255).round(),
      ];

      for (final mode in [AppThemeMode.automotive, AppThemeMode.dark, AppThemeMode.light]) {
        test('${mode.name}: OSM land is the ground, streets the theme road colour', () {
          final theme = AppTheme.build(mode: mode);
          final light = theme.brightness == Brightness.light;
          final ground = light
              ? theme.colorScheme.surfaceContainerLow
              : theme.colorScheme.surfaceContainer;
          final road = theme.extension<AppSemanticColors>()!.mapRoad;
          List<int> apply(List<int> rgb) => style(rgb, ground: ground, road: road);

          // OSM's land colour (#F2EFE9) becomes the plain ground, and so do
          // water, buildings, labels: one even surface, as in the mockups.
          for (final flat in const [
            [242, 239, 233],
            [170, 211, 223],
            [217, 208, 201],
            [0, 0, 0],
          ]) {
            expect(apply(flat), argb(ground), reason: '$flat');
          }
          // A white street is the road colour, opaque.
          expect(apply(const [255, 255, 255]), argb(road));
          // Main roads (OSM primary #FCD6A4) still read as roads: most of
          // the way from the ground to the road colour.
          final primary = apply(const [252, 214, 164]);
          final g = argb(ground);
          final r = argb(road);
          expect((primary[2] - g[2]) / (r[2] - g[2]), greaterThan(0.6));
        });
      }

      test('night roads are mid-blue on midnight (mockup 02)', () {
        final scheme = AppTheme.build(mode: AppThemeMode.automotive);
        final road = argb(scheme.extension<AppSemanticColors>()!.mapRoad);
        final ground = argb(scheme.colorScheme.surfaceContainer);
        expect(road[2], greaterThan(road[0] + 80), reason: 'blue, not grey');
        expect(road[2], inInclusiveRange(140, 200), reason: 'mid-blue, not Ion bright');
        expect(ground.sublist(0, 3), everyElement(lessThan(48)), reason: 'midnight ground');
      });
    });

    testWidgets('the camera follows the fix at most every 5 seconds', (tester) async {
      var clock = DateTime.utc(2026, 12, 12, 8);
      final h = Harness();
      final provider = LoadedTileProvider(await _tileImage(tester));
      await h.pump(
        tester,
        (l) => MapCard(onOpenMaps: () {}, tileProvider: provider, now: () => clock),
      );
      await h.giveFix(tester);
      await tester.pumpAndSettle();
      final controller = MapController.maybeOf(tester.element(find.byType(MarkerLayer)))!;
      expect(controller.camera.center.latitude, fix.latitude);

      LocationFix moved(double lat) =>
          LocationFix(latitude: lat, longitude: 79.8612, timestamp: DateTime.utc(2026, 12, 12));
      clock = clock.add(const Duration(seconds: 2));
      h.location.emit(moved(6.95));
      await tester.pump();
      await tester.pump();
      expect(controller.camera.center.latitude, fix.latitude, reason: 'too soon');

      clock = clock.add(const Duration(seconds: 4));
      h.location.emit(moved(6.96));
      await tester.pump();
      await tester.pump();
      expect(controller.camera.center.latitude, 6.96);
    });

    for (final mode in [AppThemeMode.automotive, AppThemeMode.light]) {
      testWidgets('every state fits a small card at 1.3x text in ${mode.name}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        Future<void> pumpIn(Harness h, TileProvider provider) => h.pump(
          tester,
          (l) => SizedBox(
            width: 220,
            height: 160,
            child: MapCard(onOpenMaps: () {}, tileProvider: provider, bottomInset: 8),
          ),
          mode: mode,
        );

        // No fix, with a fixable reason.
        final noFix = Harness(availability: LocationAvailability.deniedForever);
        await pumpIn(noFix, ThrowingTileProvider());
        expect(find.text('No location yet'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // A fix and tiles that load.
        final live = Harness();
        await pumpIn(live, LoadedTileProvider(await _tileImage(tester)));
        await live.giveFix(tester);
        await tester.pumpAndSettle();
        expect(find.byType(FlutterMap), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the default network tiles build with a fix (VELTRIX User-Agent)', (tester) async {
      // No provider passed and none in getIt: the card makes its own
      // NetworkTileProvider. flutter_map adds its own User-Agent unless one
      // is set, writing into the headers map, so that map must be mutable.
      final h = Harness();
      await h.pump(tester, (l) => const MapCard());
      await h.giveFix(tester);
      expect(tester.takeException(), isNull);
      final layer = tester.widget<TileLayer>(find.byType(TileLayer));
      expect(layer.tileProvider, isA<NetworkTileProvider>());
      expect(layer.tileProvider.headers['User-Agent'], AppConstants.userAgent);
    });

    testWidgets('loading tiles show the plain ground, never a placeholder grid', (tester) async {
      final h = Harness();
      // Tiles that never arrive: the map is up, nothing drawn yet.
      await h.pump(tester, (l) => MapCard(tileProvider: PendingTileProvider()));
      await h.giveFix(tester);
      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byType(PlaceholderGridLayer), findsNothing);
    });

    test('tile requests carry only the app name and version', () {
      expect(AppConstants.userAgent, 'VELTRIX/${AppConstants.appVersion} (car launcher)');
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(
        RegExp(r'^version: (\S+?)(\+\d+)?$', multiLine: true).firstMatch(pubspec)!.group(1),
        AppConstants.appVersion,
      );
    });
  });

  group('QuickPlaces', () {
    final home = {
      PlaceSlot.home: const SavedPlace(PlaceSlot.home, 'No. 24, Main Street\nDehiattakandiya'),
    };

    testWidgets('shows the four tiles with the saved address or "Tap to set"', (tester) async {
      final h = Harness(places: home);
      await h.pump(tester, (l) => QuickPlaces(columns: 2, launcher: l));
      await tester.pump();
      for (final title in ['Home', 'Work', 'Fuel', 'Parking']) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('No. 24, Main Street, Dehiattakandiya'), findsOneWidget);
      expect(find.text('Tap to set'), findsOneWidget);
      expect(find.text('Nearby'), findsNWidgets(2));
      // 2×2: Home and Work share a row, Fuel and Parking the next.
      expect(tester.getTopLeft(find.text('Home')).dy, tester.getTopLeft(find.text('Work')).dy);
      expect(
        tester.getTopLeft(find.text('Fuel')).dy,
        greaterThan(tester.getTopLeft(find.text('Home')).dy),
      );
    });

    testWidgets('home set opens the address in the default maps app', (tester) async {
      final h = Harness(places: home, mapsApp: MapsApp.waze);
      await h.pump(tester, (l) => QuickPlaces(columns: 2, launcher: l));
      await tester.pump();
      await tester.tap(find.text('Home'));
      await tester.pump();
      expect(h.launcher.calls, ['navigateTo No. 24, Main Street\nDehiattakandiya waze']);
    });

    testWidgets('home not set opens places settings', (tester) async {
      final h = Harness();
      await h.pump(tester, (l) => QuickPlaces(columns: 2, launcher: l));
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('places settings page'), findsOneWidget);
      expect(h.launcher.calls, isEmpty);
    });

    testWidgets('fuel searches nearby with the default app', (tester) async {
      final h = Harness();
      await h.pump(tester, (l) => QuickPlaces(columns: 2, launcher: l));
      await tester.tap(find.text('Fuel'));
      await tester.pump();
      await tester.tap(find.text('Parking'));
      await tester.pump();
      expect(h.launcher.calls, ['searchNearby fuel googleMaps', 'searchNearby parking googleMaps']);
    });

    testWidgets('a failed hand-off shows a snackbar', (tester) async {
      final h = Harness();
      h.launcher.result = MapsHandoff.failed;
      await h.pump(tester, (l) => QuickPlaces(columns: 2, launcher: l));
      await tester.tap(find.text('Fuel'));
      await tester.pump();
      await tester.pump();
      expect(find.text("Couldn't open a maps app"), findsOneWidget);
    });

    testWidgets('a fallback hand-off says the default app could not open', (tester) async {
      final h = Harness(mapsApp: MapsApp.waze);
      h.launcher.result = MapsHandoff.openedFallback;
      await h.pump(tester, (l) => QuickPlaces(columns: 2, launcher: l));
      await tester.tap(find.text('Fuel'));
      await tester.pump();
      await tester.pump();
      expect(find.text("Couldn't open Waze — opened another maps option"), findsOneWidget);
      expect(h.launcher.calls, ['searchNearby fuel waze']);
    });

    testWidgets('a hand-off to the default app shows no snackbar', (tester) async {
      final h = Harness();
      await h.pump(tester, (l) => QuickPlaces(columns: 2, launcher: l));
      await tester.tap(find.text('Fuel'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('fill stretches the rows at most 1.5x and top-aligns the grid', (tester) async {
      final h = Harness();
      await h.pump(
        tester,
        (l) => SizedBox(
          width: 320,
          height: 500,
          child: QuickPlaces(columns: 2, launcher: l, fill: true),
        ),
      );
      final box = tester.getRect(find.byType(QuickPlaces));
      final tiles = [
        for (final t in ['Home', 'Work', 'Fuel', 'Parking'])
          tester.getRect(find.ancestor(of: find.text(t), matching: find.byType(InkWell)).first),
      ];
      for (final r in tiles) {
        expect(r.height, closeTo(96, 0.5));
      }
      // The grid starts at the top; the slack is left at the bottom.
      expect(tiles[0].top, closeTo(box.top, 0.5));
      expect(box.bottom - tiles[3].bottom, greaterThan(100));
    });

    testWidgets('fill in an unbounded column keeps the natural tile height', (tester) async {
      final h = Harness();
      await h.pump(
        tester,
        (l) => SizedBox(
          width: 320,
          height: 100,
          child: SingleChildScrollView(child: QuickPlaces(columns: 2, launcher: l, fill: true)),
        ),
      );
      expect(tester.takeException(), isNull);
      final home = find.ancestor(of: find.text('Home'), matching: find.byType(InkWell)).first;
      expect(tester.getSize(home).height, closeTo(64, 0.5));
    });

    testWidgets('fill in a column shorter than the grid keeps the natural tile height', (
      tester,
    ) async {
      final h = Harness();
      // 2×2 needs 2 × 64 + 10 = 138 dp; the column has 120.
      await h.pump(
        tester,
        (l) => SizedBox(
          width: 320,
          height: 120,
          child: QuickPlaces(columns: 2, launcher: l, fill: true),
        ),
      );
      expect(tester.takeException(), isNull);
      final home = find.ancestor(of: find.text('Home'), matching: find.byType(InkWell)).first;
      expect(tester.getSize(home).height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      // Still reachable: the last row scrolls into view, never overflows.
      await tester.ensureVisible(find.text('Parking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Parking'));
      await tester.pump();
      expect(h.launcher.calls, ['searchNearby parking googleMaps']);
    });

    for (final mode in [AppThemeMode.automotive, AppThemeMode.light]) {
      testWidgets('fits a narrow panel at 1.3x text in ${mode.name}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final h = Harness(
          places: {
            PlaceSlot.home: const SavedPlace(
              PlaceSlot.home,
              'A very long address that cannot possibly fit in one line of a tile',
            ),
          },
        );
        await h.pump(
          tester,
          (l) => SizedBox(width: 308, child: QuickPlaces(columns: 2, launcher: l)),
          mode: mode,
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        for (final tile in ['Home', 'Work', 'Fuel', 'Parking']) {
          expect(
            tester
                .getSize(find.ancestor(of: find.text(tile), matching: find.byType(InkWell)).first)
                .height,
            greaterThanOrEqualTo(56),
          );
        }
      });
    }
  });
}
