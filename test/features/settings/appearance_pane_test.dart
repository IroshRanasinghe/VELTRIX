import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/day_night_cubit.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/settings/presentation/widgets/layout_style_card.dart';
import 'package:veltrix/features/settings/presentation/widgets/panes/appearance_pane.dart';
import 'package:veltrix/features/settings/presentation/widgets/settings_rows.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';
import '../../helpers/vehicle_fakes.dart';

ThemeData _activeTheme(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(AppearancePane)));

const _red = 0xFFC8151E;
const _redCar = VehicleProfile(makeId: 'toyota', modelId: 'raize', year: 2022, customArgb: _red);
const _greyCar = VehicleProfile(
  makeId: 'toyota',
  modelId: 'raize',
  year: 2022,
  customArgb: 0xFF80858C,
);

Future<TestApp> _pumpAppearance(
  WidgetTester tester, {
  AppSettings stored = const AppSettings(),
  FakeVehicleProfileRepository? vehicle,
  LocationAvailability location = LocationAvailability.available,
  Size size = const Size(1280, 720),
}) async {
  setMediaScreen(tester, size);
  final app = TestApp(stored: stored, vehicleProfiles: vehicle, location: location);
  await app.pump(tester, initialLocation: SettingsGroup.appearance.path);
  return app;
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(getIt.reset);

  testWidgets('choosing Always day switches the app to the day theme', (tester) async {
    final app = await _pumpAppearance(
      tester,
      stored: const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysNight)),
    );
    expect(_activeTheme(tester).brightness, Brightness.dark);

    await _tapText(tester, DayNightMode.alwaysDay.label);

    expect(_activeTheme(tester).brightness, Brightness.light);
    verify(
      () => app.repository.saveTheme(const ThemePreferences(dayNight: DayNightMode.alwaysDay)),
    ).called(1);
  });

  testWidgets('follows mockup 17: no night style, sublabels only on Auto and Follow car', (
    tester,
  ) async {
    await _pumpAppearance(
      tester,
      stored: const AppSettings(
        theme: ThemePreferences(dayNight: DayNightMode.alwaysNight, mode: AppThemeMode.dark),
      ),
    );
    final pane = find.byType(AppearancePane);
    Finder inPane(String text) => find.descendant(of: pane, matching: find.text(text));
    expect(inPane('NIGHT STYLE'), findsNothing);
    expect(inPane(AppThemeMode.automotive.label), findsNothing);
    expect(inPane(AppThemeMode.dark.label), findsNothing);
    expect(inPane(AppThemeMode.light.label), findsNothing);
    expect(inPane('Sunset & sunrise'), findsOneWidget);
    expect(inPane('Headlight / unit night signal'), findsOneWidget);
  });

  testWidgets('accent chips: Match my car then the 7 mockup accents, as small pills', (
    tester,
  ) async {
    await _pumpAppearance(tester);
    const names = ['Match my car', 'Ion', 'Blue', 'Teal', 'Green', 'Amber', 'Red', 'Violet'];
    expect(AccentColorOption.values.map((a) => a.label), names.skip(1));
    // One row at 1280x720 is checked in the real-font render: the test
    // font draws every glyph a full em wide, so the chips wrap here.
    // Reading order (rows, then left to right) matches the mockup.
    final positions = [for (final n in names) tester.getTopLeft(find.text(n))];
    for (var i = 1; i < positions.length; i++) {
      final prev = positions[i - 1];
      final cur = positions[i];
      expect(cur.dy > prev.dy || (cur.dy == prev.dy && cur.dx > prev.dx), isTrue);
    }
    // Each chip's hit area is 56 dp tall around a ~36 dp drawn pill.
    for (final n in names) {
      final chip = find.ancestor(of: find.text(n), matching: find.byType(GestureDetector)).first;
      expect(tester.getSize(chip).height, greaterThanOrEqualTo(56));
      final pill = find.ancestor(of: find.text(n), matching: find.byType(Container)).first;
      expect(tester.getSize(pill).height, lessThan(44));
    }
  });

  testWidgets('only the selected chip label is bold', (tester) async {
    await _pumpAppearance(tester);
    FontWeight? weightOf(String text) => tester.widget<Text>(find.text(text)).style?.fontWeight;
    expect(weightOf('Ion'), FontWeight.w600);
    expect(weightOf('Blue'), FontWeight.w400);
    expect(weightOf('Match my car'), FontWeight.w400);
  });

  testWidgets('full screen sits in the right column with the mockup subtitle', (tester) async {
    await _pumpAppearance(tester);
    final pane = tester.getRect(find.byType(AppearancePane));
    final row = tester.getRect(find.widgetWithText(SettingsSwitchRow, 'Full screen'));
    expect(row.left, greaterThan(pane.center.dx));
    expect(find.text('Hide Android status and navigation bars'), findsOneWidget);
  });

  testWidgets('speed-coloured gauge is the left cell of the switch row, beside full screen', (
    tester,
  ) async {
    await _pumpAppearance(tester);
    final pane = tester.getRect(find.byType(AppearancePane));
    final gauge = tester.getRect(find.widgetWithText(SettingsSwitchRow, 'Speed-coloured gauge'));
    final fullScreen = tester.getRect(find.widgetWithText(SettingsSwitchRow, 'Full screen'));
    expect(gauge.right, lessThan(pane.center.dx));
    expect(gauge.top, fullScreen.top);
  });

  testWidgets('home layout sits between day/night and accent', (tester) async {
    await _pumpAppearance(tester);
    final dayNight = tester.getRect(find.text('DAY / NIGHT'));
    final layout = tester.getRect(find.byType(LayoutStyleCard).first);
    final accent = tester.getRect(find.text('Match my car'));
    expect(layout.top, greaterThan(dayNight.bottom));
    expect(layout.bottom, lessThan(accent.top));
  });

  testWidgets('match my car with grey paint explains the Ion fallback', (tester) async {
    await _pumpAppearance(tester, vehicle: FakeVehicleProfileRepository(_greyCar));

    await _tapText(tester, 'Match my car');

    expect(
      find.text('Your paint (Custom #80858C) is too neutral to use as an accent, so Ion is used.'),
      findsOneWidget,
    );
    expect(_activeTheme(tester).colorScheme.primary, Color(AccentColorOption.cyan.argb));
  });

  testWidgets('match my car with red paint recolours primary', (tester) async {
    final app = await _pumpAppearance(tester, vehicle: FakeVehicleProfileRepository(_redCar));

    await _tapText(tester, 'Match my car');

    // At night the paint is lifted until it reads on the surface (4.5:1).
    final theme = _activeTheme(tester);
    expect(
      theme.colorScheme.primary,
      AppTheme.readableOn(const Color(_red), theme.scaffoldBackgroundColor),
    );
    expect(find.textContaining('too neutral'), findsNothing);
    verify(() => app.repository.saveTheme(const ThemePreferences(matchVehicle: true))).called(1);
  });

  testWidgets('match my car with no car set up says which accent is used', (tester) async {
    await _pumpAppearance(
      tester,
      stored: const AppSettings(
        theme: ThemePreferences(matchVehicle: true, accent: AccentColorOption.green),
      ),
    );
    expect(
      find.text('No car is set up yet, so ${AccentColorOption.green.label} is used.'),
      findsOneWidget,
    );
  });

  testWidgets('picking an accent turns match my car off', (tester) async {
    final app = await _pumpAppearance(
      tester,
      stored: const AppSettings(theme: ThemePreferences(matchVehicle: true)),
      vehicle: FakeVehicleProfileRepository(_redCar),
    );
    await _tapText(tester, AccentColorOption.green.label);

    expect(_activeTheme(tester).colorScheme.primary, Color(AccentColorOption.green.argb));
    verify(
      () => app.repository.saveTheme(const ThemePreferences(accent: AccentColorOption.green)),
    ).called(1);
  });

  group('Follow car is honest about the missing signal', () {
    testWidgets('with a fix it says it uses sunset and sunrise', (tester) async {
      final app = await _pumpAppearance(
        tester,
        stored: const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.followCar)),
      );
      app.locationRepository.emit(
        LocationFix(latitude: 6.9, longitude: 79.8, timestamp: DateTime.utc(2026, 12, 12)),
      );
      await tester.pumpAndSettle();
      expect(app.dayNightCubit.state.basis, DayNightBasis.sun);
      expect(app.dayNightCubit.state.carSignalUnavailable, isTrue);

      expect(find.text('Not available on this unit — using sunset and sunrise'), findsOneWidget);
    });

    testWidgets('without a fix it says it uses the clock', (tester) async {
      final app = await _pumpAppearance(
        tester,
        stored: const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.followCar)),
        location: LocationAvailability.denied,
      );
      expect(app.dayNightCubit.state.basis, DayNightBasis.clockFallback);

      expect(
        find.text('Not available on this unit — using the clock until GPS has a fix'),
        findsOneWidget,
      );
    });

    testWidgets('Auto without a fix says it uses the clock', (tester) async {
      await _pumpAppearance(tester, location: LocationAvailability.denied);
      expect(find.text('Using the clock until GPS has a fix'), findsOneWidget);
    });
  });

  testWidgets('full screen switch persists', (tester) async {
    final app = await _pumpAppearance(tester);
    await _tapText(tester, 'Full screen');
    verify(() => app.repository.saveUi(const UiPreferences(fullScreen: false))).called(1);
  });

  testWidgets('appearance shows three layout cards with Hero selected by default', (tester) async {
    await _pumpAppearance(tester);
    final cards = find.byType(LayoutStyleCard);
    expect(cards, findsNWidgets(3));
    for (final style in HomeStyle.values) {
      final card = tester.widget<LayoutStyleCard>(
        find.widgetWithText(LayoutStyleCard, style.label),
      );
      expect(card.selected, style == HomeStyle.hero);
    }
    expect(find.text('Phones always use Hero'), findsNothing);
  });

  testWidgets('choosing a layout selects it and saves it', (tester) async {
    final app = await _pumpAppearance(tester);
    await _tapText(tester, HomeStyle.atlas.label);
    expect(
      tester.widget<LayoutStyleCard>(find.widgetWithText(LayoutStyleCard, 'Atlas')).selected,
      isTrue,
    );
    verify(
      () => app.repository.saveDashboard(const DashboardPreferences(homeStyle: HomeStyle.atlas)),
    ).called(1);
  });

  testWidgets('a layout that cannot be saved says so', (tester) async {
    final app = await _pumpAppearance(tester);
    when(
      () => app.repository.saveDashboard(any()),
    ).thenAnswer((_) async => const Failed(StorageFailure()));
    await _tapText(tester, HomeStyle.atlas.label);
    expect(find.text('Could not save the Home layout'), findsOneWidget);
  });

  testWidgets('the stored layout is shown selected', (tester) async {
    await _pumpAppearance(
      tester,
      stored: const AppSettings(dashboard: DashboardPreferences(homeStyle: HomeStyle.cockpit)),
    );
    expect(
      tester.widget<LayoutStyleCard>(find.widgetWithText(LayoutStyleCard, 'Cockpit')).selected,
      isTrue,
    );
  });

  testWidgets('layout picker works while moving', (tester) async {
    final app = await _pumpAppearance(tester);
    await startMoving(tester, app);

    await _tapText(tester, HomeStyle.cockpit.label);

    expect(
      tester.widget<LayoutStyleCard>(find.widgetWithText(LayoutStyleCard, 'Cockpit')).selected,
      isTrue,
    );
    verify(
      () => app.repository.saveDashboard(const DashboardPreferences(homeStyle: HomeStyle.cockpit)),
    ).called(1);
  });

  testWidgets('phones say they always use Hero', (tester) async {
    await _pumpAppearance(tester, size: const Size(390, 844));
    await tester.ensureVisible(find.text('Phones always use Hero'));
    expect(find.text('Phones always use Hero'), findsOneWidget);
  });

  testWidgets('speed-coloured gauge switch persists', (tester) async {
    final app = await _pumpAppearance(tester);
    await _tapText(tester, 'Speed-coloured gauge');
    verify(() => app.repository.saveUi(const UiPreferences(speedColouredGauge: false))).called(1);
  });

  testWidgets('controls stay usable while moving', (tester) async {
    final app = await _pumpAppearance(tester);
    await startMoving(tester, app);

    final alwaysDay = find.text(DayNightMode.alwaysDay.label);
    await tester.ensureVisible(alwaysDay);
    await tester.tap(alwaysDay);
    await tester.pumpAndSettle();

    verify(() => app.repository.saveTheme(any())).called(1);
    expect(
      find.descendant(of: find.byType(AppearancePane), matching: find.byIcon(Icons.lock_rounded)),
      findsNothing,
    );
  });

  group('fits every screen', () {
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
          await _pumpAppearance(
            tester,
            size: screen.value,
            stored: AppSettings(theme: theme.value.copyWith(matchVehicle: true)),
            vehicle: FakeVehicleProfileRepository(_greyCar),
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(AppearancePane), findsOneWidget);
        });
      }
    }
  });
}
