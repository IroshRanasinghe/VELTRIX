import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/day_night_cubit.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/settings/presentation/widgets/layout_style_card.dart';
import 'package:veltrix/features/settings/presentation/widgets/panes/appearance_pane.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/shared/components/moving_lock.dart';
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

  testWidgets('choosing Graphite persists the night style', (tester) async {
    final app = await _pumpAppearance(
      tester,
      stored: const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysNight)),
    );
    await _tapText(tester, AppThemeMode.dark.label);
    verify(
      () => app.repository.saveTheme(
        const ThemePreferences(dayNight: DayNightMode.alwaysNight, mode: AppThemeMode.dark),
      ),
    ).called(1);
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

    expect(_activeTheme(tester).colorScheme.primary, const Color(_red));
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

  testWidgets('controls are locked while moving', (tester) async {
    final app = await _pumpAppearance(tester);
    await startMoving(tester, app);

    final alwaysDay = find.text(DayNightMode.alwaysDay.label);
    await tester.ensureVisible(alwaysDay);
    await tester.tap(alwaysDay, warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Match my car'), warnIfMissed: false);
    await tester.pumpAndSettle();

    verifyNever(() => app.repository.saveTheme(any()));
    // Day/night, style, accent and full screen: each row is locked.
    expect(
      find.descendant(of: find.byType(AppearancePane), matching: find.byType(MovingLock)),
      findsNWidgets(4),
    );
    expect(
      find.descendant(of: find.byType(AppearancePane), matching: find.byIcon(Icons.lock_rounded)),
      findsNWidgets(4),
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
