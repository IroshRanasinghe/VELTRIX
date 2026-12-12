import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/app/theme/app_tokens.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/responsive/screen_info.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/vehicle/data/datasources/vehicle_catalogue_parser.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_catalogue.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/features/vehicle/presentation/bloc/garage_cubit.dart';
import 'package:veltrix/features/vehicle/presentation/layout/garage_layout.dart';
import 'package:veltrix/features/vehicle/presentation/pages/garage_page.dart';
import 'package:veltrix/features/vehicle/presentation/widgets/garage_sections.dart';
import 'package:veltrix/features/vehicle/presentation/widgets/vehicle_artwork.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';
import '../../helpers/vehicle_fakes.dart';

const _saved = VehicleProfile(
  makeId: 'honda',
  modelId: 'vezel-hybrid',
  year: 2019,
  variantId: 'hybrid',
  paintId: 'morpho-blue-pearl',
);

/// The first paint of the Aqua's palette, gloss finish.
const _firstPaint = VehicleProfile(
  makeId: 'toyota',
  modelId: 'aqua',
  year: 2013,
  variantId: 'hybrid',
  paintId: 'super-white-ii',
);

Future<void> _startMoving(WidgetTester tester, TestApp app) async {
  app.locationRepository.emit(
    LocationFix(
      latitude: 6.9,
      longitude: 79.8,
      timestamp: DateTime.utc(2026, 12, 12),
      speedMps: 15,
    ),
  );
  await tester.pump();
  await tester.pump();
  expect(app.drivingStateCubit.state.moving, isTrue);
}

void main() {
  tearDown(getIt.reset);

  group('layouts', () {
    test('each screen class gets its own composition', () {
      GarageLayout of(double w, double h) => GarageLayout.of(ScreenInfo(size: Size(w, h)));
      expect(of(1920, 720), GarageLayout.wide);
      expect(of(1280, 720), GarageLayout.wide);
      expect(of(1024, 768), GarageLayout.wide);
      expect(of(1280, 480), GarageLayout.compactLandscape);
      expect(of(800, 480), GarageLayout.compactLandscape);
      expect(of(844, 390), GarageLayout.compactLandscape);
      expect(of(820, 1180), GarageLayout.tablet);
      expect(of(390, 844), GarageLayout.phone);
      expect(of(1920, 1080), GarageLayout.desktop);
      expect(of(2560, 1440), GarageLayout.desktop);
    });
  });

  group('fits every screen', () {
    for (final MapEntry(key: name, value: size) in mediaScreens.entries) {
      testWidgets('empty garage on $name', (tester) async {
        setMediaScreen(tester, size);
        await TestApp().pump(tester, initialLocation: FeatureDestination.vehicle.path);
        expect(tester.takeException(), isNull);
        expect(find.text('Choose your vehicle'), findsWidgets);
        expect(find.text('Nothing saved'), findsOneWidget);
        expect(find.text('Save vehicle'), findsOneWidget);
      });

      testWidgets('saved vehicle on $name', (tester) async {
        setMediaScreen(tester, size);
        await TestApp(
          vehicleProfiles: FakeVehicleProfileRepository(_saved),
        ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
        expect(tester.takeException(), isNull);
        // The paint name is the headline, as in garage-v3.
        expect(find.text('Morpho Blue Pearl'), findsWidgets);
        expect(find.textContaining('Honda Vezel'), findsWidgets);
        expect(find.text('Shown on dashboard'), findsOneWidget);
        expect(find.text('Save vehicle'), findsOneWidget);
        expect(find.byType(GarageStage), findsOneWidget);
      });
    }
  });

  testWidgets('every theme mode fits every screen', (tester) async {
    for (final mode in AppThemeMode.values) {
      for (final MapEntry(key: name, value: size) in mediaScreens.entries) {
        setMediaScreen(tester, size);
        await getIt.reset();
        await TestApp(
          stored: AppSettings(
            theme: mode == AppThemeMode.light
                ? const ThemePreferences(dayNight: DayNightMode.alwaysDay)
                : ThemePreferences(mode: mode),
          ),
          vehicleProfiles: FakeVehicleProfileRepository(_saved),
        ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
        expect(tester.takeException(), isNull, reason: '$mode · $name');
        expect(find.text('Save vehicle'), findsOneWidget, reason: '$mode · $name');
      }
    }
  });

  testWidgets('large text (1.3x) on short head units and a small phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in const [Size(800, 480), Size(1280, 480), Size(844, 390), Size(375, 667)]) {
      for (final profile in const [null, _saved]) {
        setMediaScreen(tester, size);
        await getIt.reset();
        await TestApp(
          vehicleProfiles: FakeVehicleProfileRepository(profile),
        ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
        expect(tester.takeException(), isNull, reason: '$size · $profile');
      }
    }
  });

  testWidgets('wide head units show the rail, stage and picker side by side', (tester) async {
    setMediaScreen(tester, const Size(1440, 720));
    await TestApp(
      vehicleProfiles: FakeVehicleProfileRepository(_saved),
    ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
    expect(find.text('CAR MODEL'), findsOneWidget);
    expect(find.text('PAINT · 12'), findsOneWidget);
    expect(find.text('Gloss'), findsOneWidget);
    expect(find.text('Metallic'), findsOneWidget);
    expect(find.text('Matte'), findsOneWidget);
    expect(find.bySemanticsLabel('Custom colour, pick any colour'), findsOneWidget);
    expect(find.textContaining('not an exact factory paint match'), findsOneWidget);
    final stage = tester.getRect(find.byType(GarageStage));
    final picker = tester.getRect(find.text('CAR MODEL'));
    expect(picker.left, greaterThan(stage.right - 1), reason: 'picker on the right');
    expect(find.byType(BackButton), findsNothing, reason: 'the rail navigates');
  });

  group('mockup 06 structure', () {
    testWidgets('wide garage shows stage left and picker right at 1280x720', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await TestApp(
        vehicleProfiles: FakeVehicleProfileRepository(_saved),
      ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
      final stage = tester.getRect(find.byType(GarageStage));
      final picker = tester.getRect(find.byType(GaragePickerPanel));
      expect(stage.left, lessThan(picker.left));
      expect(picker.width, inInclusiveRange(460, 520));
    });

    for (final size in const [Size(1280, 720), Size(800, 480), Size(844, 390), Size(375, 667)]) {
      testWidgets('paint swatches are round and at least 56dp at $size', (tester) async {
        setMediaScreen(tester, size);
        await TestApp(
          vehicleProfiles: FakeVehicleProfileRepository(_saved),
        ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
        final medallions = find.byType(GaragePaintMedallion);
        expect(medallions, findsWidgets);
        for (final element in medallions.evaluate()) {
          final box = element.renderObject! as RenderBox;
          expect(box.size.width, box.size.height, reason: 'round');
          expect(box.size.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
        }
      });
    }

    testWidgets('wide medallions are 90dp and Custom colour is last', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await TestApp(
        vehicleProfiles: FakeVehicleProfileRepository(_saved),
      ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
      final medallions = tester.widgetList<GaragePaintMedallion>(find.byType(GaragePaintMedallion));
      expect(medallions.first.size, GarageMetrics.medallion);
      expect(medallions.last.custom, isTrue);
    });

    testWidgets('selected medallion shows ON tag', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await TestApp(
        vehicleProfiles: FakeVehicleProfileRepository(_saved),
      ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
      expect(find.text('ON'), findsOneWidget);
    });

    testWidgets('stage shows paint name, model and finish', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      await TestApp(
        vehicleProfiles: FakeVehicleProfileRepository(_firstPaint),
      ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
      Finder onStage(Finder f) => find.descendant(of: find.byType(GarageStage), matching: f);
      expect(onStage(find.text('Super White II')), findsOneWidget);
      expect(onStage(find.textContaining('Toyota Aqua')), findsOneWidget);
      expect(onStage(find.textContaining('Gloss')), findsOneWidget);
    });

    testWidgets('phones scroll preview, model, medallions, then Save', (tester) async {
      setMediaScreen(tester, const Size(375, 667));
      await TestApp(
        vehicleProfiles: FakeVehicleProfileRepository(_saved),
      ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
      double top(Finder f) => tester.getRect(f).top;
      final model = find.bySemanticsLabel(RegExp('^Car model:'));
      expect(top(find.byType(GarageStage)), lessThan(top(model)));
      expect(top(model), lessThan(top(find.byType(GaragePaintMedallion).first)));
      expect(top(find.byType(GaragePaintMedallion).last), lessThan(top(find.text('Save vehicle'))));
      // Four medallions per row.
      final firstRow = find
          .byType(GaragePaintMedallion)
          .evaluate()
          .where(
            (e) =>
                (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy ==
                top(find.byType(GaragePaintMedallion).first),
          );
      expect(firstRow, hasLength(4));
    });
  });

  testWidgets('light theme renders the garage', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await TestApp(
      stored: const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysDay)),
      vehicleProfiles: FakeVehicleProfileRepository(_saved),
    ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
    expect(tester.takeException(), isNull);
    expect(find.text('Morpho Blue Pearl'), findsWidgets);
  });

  testWidgets('choose, colour and save a vehicle; Home then shows it', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = TestApp();
    final router = await app.pump(tester, initialLocation: AppRoutes.home);
    expect(find.text('Not set up'), findsOneWidget);
    await tester.tap(find.text('Not set up'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, FeatureDestination.vehicle.path);

    await tester.tap(find.bySemanticsLabel(RegExp('^Car model: none')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'aqua');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toyota Aqua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2013'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Toyota Aqua'), findsWidgets);
    expect(find.text('Not saved yet'), findsOneWidget);

    await tester.ensureVisible(find.bySemanticsLabel('Super Red V'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Super Red V'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Metallic'));
    await tester.pumpAndSettle();
    expect(find.text('Super Red V'), findsWidgets);
    await tester.tap(find.text('Save vehicle'));
    await tester.pumpAndSettle();
    expect(
      app.vehicleProfileRepository.saves.single,
      const VehicleProfile(
        makeId: 'toyota',
        modelId: 'aqua',
        year: 2013,
        variantId: 'hybrid',
        paintId: 'super-red-v',
        finish: PaintFinish.metallic,
      ),
    );
    expect(find.text('Vehicle saved. It now appears on Home.'), findsOneWidget);
    expect(find.text('Shown on dashboard'), findsOneWidget);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home);
    expect(find.text('Toyota Aqua · 2013'), findsOneWidget);
    expect(find.text('MY VEHICLE · SUPER RED V'), findsOneWidget);
  });

  testWidgets('a custom colour is picked from the Custom colour medallion', (tester) async {
    setMediaScreen(tester, const Size(1440, 720));
    final app = TestApp(vehicleProfiles: FakeVehicleProfileRepository(_saved));
    await app.pump(tester, initialLocation: FeatureDestination.vehicle.path);
    await tester.ensureVisible(find.bySemanticsLabel('Custom colour, pick any colour'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Custom colour, pick any colour'));
    await tester.pumpAndSettle();
    expect(find.text('Use colour'), findsOneWidget);
    await tester.tap(find.text('Use colour'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Custom #'), findsWidgets);
    expect(find.text('Unsaved changes'), findsOneWidget);
  });

  testWidgets('garage pickers are locked while moving', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = TestApp(vehicleProfiles: FakeVehicleProfileRepository(_saved));
    await app.pump(tester, initialLocation: FeatureDestination.vehicle.path);
    final cubit = tester.element(find.byType(GarageView)).read<GarageCubit>();
    final initial = cubit.state.draft.paintId;
    expect(find.bySemanticsLabel(RegExp('Locked while driving')), findsNothing);

    // Parked: the same tap changes the paint, so the locked check below
    // isn't vacuous.
    await tester.ensureVisible(find.byType(GaragePaintMedallion).at(1));
    await tester.tap(find.byType(GaragePaintMedallion).at(1));
    await tester.pump();
    final picked = cubit.state.draft.paintId;
    expect(picked, isNot(initial));

    await _startMoving(tester, app);
    expect(find.bySemanticsLabel(RegExp('Locked while driving')), findsOneWidget);
    await tester.tap(find.byType(GaragePaintMedallion).at(2), warnIfMissed: false);
    await tester.pump();
    expect(cubit.state.draft.paintId, picked);
  });

  testWidgets('the model search closes when the car starts moving', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = TestApp(vehicleProfiles: FakeVehicleProfileRepository(_saved));
    await app.pump(tester, initialLocation: FeatureDestination.vehicle.path);
    await tester.tap(find.byType(ModelSelector));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    await _startMoving(tester, app);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('leaving with unsaved changes asks first', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = TestApp(vehicleProfiles: FakeVehicleProfileRepository(_saved));
    final router = await app.pump(tester, initialLocation: AppRoutes.home);
    unawaited(router.push(FeatureDestination.vehicle.path));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('Lunar Silver Metallic'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Lunar Silver Metallic'));
    await tester.pumpAndSettle();
    expect(find.text('Unsaved changes'), findsOneWidget);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, FeatureDestination.vehicle.path);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard and leave'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home);
    expect(app.vehicleProfileRepository.saves, isEmpty);
  });

  testWidgets('phones go back with the back button, asking first when dirty', (tester) async {
    setMediaScreen(tester, const Size(390, 844));
    final app = TestApp(vehicleProfiles: FakeVehicleProfileRepository(_saved));
    final router = await app.pump(tester, initialLocation: AppRoutes.home);
    unawaited(router.push(FeatureDestination.vehicle.path));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('Lunar Silver Metallic'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Lunar Silver Metallic'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard and leave'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home);
  });

  testWidgets('reset asks, then empties the garage', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = TestApp(vehicleProfiles: FakeVehicleProfileRepository(_saved));
    await app.pump(tester, initialLocation: FeatureDestination.vehicle.path);
    await tester.tap(find.byTooltip('Reset vehicle'));
    await tester.pumpAndSettle();
    expect(find.text('Reset vehicle?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();
    expect(app.vehicleProfileRepository.clears, 1);
    expect(find.text('Choose your vehicle'), findsWidgets);
    expect(find.byTooltip('Reset vehicle'), findsNothing);
  });

  testWidgets('a photo replaces the illustration and disables paints', (tester) async {
    setMediaScreen(tester, const Size(1440, 720));
    final photos = FakeVehiclePhotoRepository()..nextPick = const Success('/missing/photo.jpg');
    await TestApp(
      vehicleProfiles: FakeVehicleProfileRepository(_saved),
      vehiclePhotos: photos,
    ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
    await tester.tap(find.text('Use my own photo'));
    await tester.pump();
    expect(find.textContaining("can't be applied"), findsOneWidget);
    expect(find.text('Your photo'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();
    expect(find.textContaining("can't be applied"), findsNothing);
    expect(find.text('Use my own photo'), findsOneWidget);
  });

  testWidgets('catalogue failure offers a retry', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final catalogue = FakeVehicleCatalogueRepository()..fail = true;
    await TestApp(
      vehicleCatalogue: catalogue,
    ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
    expect(find.text('The vehicle list is unavailable'), findsOneWidget);
    catalogue.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your vehicle'), findsWidgets);
  });

  group('model photos (garage-v3)', () {
    /// Every car painter on the Garage stage and in the paint medallions.
    List<VehicleArtworkPainter> carPainters(WidgetTester tester) => [
      for (final scope in [find.byType(GarageStage), find.byType(GaragePaintMedallion)])
        ...tester
            .widgetList<CustomPaint>(find.descendant(of: scope, matching: find.byType(CustomPaint)))
            .map((p) => p.painter)
            .whereType<VehicleArtworkPainter>(),
    ];

    testWidgets(
      'stage and medallions draw the recoloured photo once it loads',
      (tester) async {
        setMediaScreen(tester, const Size(1280, 720));
        final image = bundledCatalogue().makes.first.models.first.image!;
        final loaded = await tester.runAsync(() => CarImageData.load(image));
        expect(loaded, isNotNull);
        await TestApp(
          vehicleProfiles: FakeVehicleProfileRepository(_firstPaint),
        ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
        final painters = carPainters(tester);
        // The stage plus the Aqua's 11 catalogue paints.
        expect(painters.length, greaterThanOrEqualTo(12));
        expect(painters.every((p) => p.images != null && !p.hideCar), isTrue);
        expect(tester.takeException(), isNull);
      },
      // The supplied photos are local only (git-ignored, spec 6.6).
      skip: !File('assets/cars/toyota_aqua_base.png').existsSync(),
    );

    testWidgets('a missing photo falls back to the illustration without errors', (tester) async {
      setMediaScreen(tester, const Size(1280, 720));
      final json = bundledCatalogueJson();
      final aqua = ((json['makes']! as List).first as Map)['models'] as List;
      (aqua.first as Map)['image'] = {
        'base': 'assets/cars/missing_base.png',
        'paint': 'assets/cars/missing_paint.png',
      };
      await TestApp(
        vehicleCatalogue: FakeVehicleCatalogueRepository(
          const VehicleCatalogueParser().parse(json),
        ),
        vehicleProfiles: FakeVehicleProfileRepository(_firstPaint),
      ).pump(tester, initialLocation: FeatureDestination.vehicle.path);
      // Let the asset loads fail for real.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      final painters = carPainters(tester);
      expect(painters, isNotEmpty);
      expect(painters.every((p) => p.images == null && !p.hideCar), isTrue);
      expect(find.byIcon(Icons.broken_image), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
