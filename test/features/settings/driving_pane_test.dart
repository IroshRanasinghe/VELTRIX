import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/navigation/domain/maps_app.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/settings/presentation/widgets/panes/driving_pane.dart';
import 'package:veltrix/features/settings/presentation/widgets/settings_rows.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';

Future<TestApp> _pumpDriving(
  WidgetTester tester, {
  AppSettings stored = const AppSettings(),
  Size size = const Size(1280, 720),
  Set<MapsApp> installed = const {MapsApp.googleMaps, MapsApp.waze},
}) async {
  setMediaScreen(tester, size);
  final app = TestApp(stored: stored, installedMapsApps: installed);
  await app.pump(tester, initialLocation: SettingsGroup.driving.path);
  return app;
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

bool _animationsDisabled(WidgetTester tester) =>
    MediaQuery.of(tester.element(find.byType(DrivingPane))).disableAnimations;

void main() {
  tearDown(getIt.reset);

  testWidgets('car computer speed source is disabled with reason', (tester) async {
    final app = await _pumpDriving(tester);

    expect(find.text(SpeedSource.carComputer.label), findsOneWidget);
    expect(find.text('Needs an OBD-II adapter'), findsOneWidget);
    await tester.tap(find.text(SpeedSource.carComputer.label), warnIfMissed: false);
    await tester.pumpAndSettle();

    verifyNever(() => app.repository.saveGeneral(any()));
    expect(app.generalSettingsCubit.state.speedSource, SpeedSource.auto);
    final option = tester.getSemantics(find.text(SpeedSource.carComputer.label));
    expect(option.flagsCollection.isEnabled, Tristate.isFalse);
  });

  testWidgets('motion Off disables animations', (tester) async {
    await _pumpDriving(tester);
    expect(_animationsDisabled(tester), isFalse);

    await _tapText(tester, MotionLevel.off.label);

    expect(_animationsDisabled(tester), isTrue);
  });

  testWidgets('motion Reduced disables animations too', (tester) async {
    await _pumpDriving(tester);
    await _tapText(tester, MotionLevel.reduced.label);
    expect(_animationsDisabled(tester), isTrue);

    await _tapText(tester, MotionLevel.full.label);
    expect(_animationsDisabled(tester), isFalse);
  });

  testWidgets('stored Off motion disables animations on open', (tester) async {
    await _pumpDriving(
      tester,
      stored: const AppSettings(ui: UiPreferences(motion: MotionLevel.off)),
    );
    expect(_animationsDisabled(tester), isTrue);
  });

  testWidgets('car computer looks like its siblings: one line, reason under the segment', (
    tester,
  ) async {
    await _pumpDriving(tester);
    final car = find.text(SpeedSource.carComputer.label);
    final gps = find.text(SpeedSource.gps.label);
    Size optionOf(Finder label) =>
        tester.getSize(find.ancestor(of: label, matching: find.byType(InkWell)).first);
    expect(optionOf(car).height, optionOf(gps).height);
    final reason = tester.getRect(find.text('Needs an OBD-II adapter'));
    expect(reason.top, greaterThan(tester.getRect(car).bottom));
  });

  testWidgets('density Compact makes the app theme compact', (tester) async {
    await _pumpDriving(tester);
    VisualDensity density() => Theme.of(tester.element(find.byType(DrivingPane))).visualDensity;
    expect(density(), VisualDensity.standard);

    await _tapText(tester, DisplayDensity.compact.label);
    expect(density(), VisualDensity.compact);

    await _tapText(tester, DisplayDensity.comfort.label);
    expect(density(), VisualDensity.standard);
  });

  testWidgets('choices persist', (tester) async {
    final app = await _pumpDriving(tester);

    await _tapText(tester, 'mph · mi');
    await _tapText(tester, SpeedSource.gps.label);
    await _tapText(tester, DisplayDensity.compact.label);
    await _tapText(tester, MotionLevel.reduced.label);

    verify(
      () => app.repository.saveGeneral(const GeneralSettings(units: UnitSystem.imperial)),
    ).called(1);
    verify(
      () => app.repository.saveGeneral(
        const GeneralSettings(units: UnitSystem.imperial, speedSource: SpeedSource.gps),
      ),
    ).called(1);
    verify(
      () => app.repository.saveUi(const UiPreferences(density: DisplayDensity.compact)),
    ).called(1);
    verify(
      () => app.repository.saveUi(
        const UiPreferences(density: DisplayDensity.compact, motion: MotionLevel.reduced),
      ),
    ).called(1);
  });

  testWidgets('controls stay usable while moving', (tester) async {
    final app = await _pumpDriving(tester);
    await startMoving(tester, app);

    await tester.tap(find.text('mph · mi'));
    await tester.pumpAndSettle();

    verify(() => app.repository.saveGeneral(any())).called(1);
    expect(
      find.descendant(of: find.byType(DrivingPane), matching: find.byIcon(Icons.lock_rounded)),
      findsNothing,
    );
  });

  group('default maps app', () {
    testWidgets('shows the current app and is not locked while moving', (tester) async {
      final app = await _pumpDriving(
        tester,
        stored: const AppSettings(general: GeneralSettings(mapsApp: MapsApp.waze)),
      );
      expect(find.text('Default maps app'), findsOneWidget);
      expect(find.text('Waze'), findsOneWidget);

      await startMoving(tester, app);
      await _tapText(tester, 'Default maps app');
      expect(find.byType(SimpleDialog), findsOneWidget);
    });

    testWidgets('sits in the right column under Motion, as in mockup 18', (tester) async {
      await _pumpDriving(tester);
      final pane = tester.getRect(find.byType(DrivingPane));
      final row = tester.getRect(find.widgetWithText(SettingsNavRow, 'Default maps app'));
      final motion = tester.getRect(find.text('MOTION'));
      expect(row.left, greaterThan(pane.center.dx));
      expect(row.top, greaterThan(motion.bottom));
    });

    testWidgets('driving pane lists only installed maps apps', (tester) async {
      await _pumpDriving(tester, installed: {MapsApp.waze});

      await _tapText(tester, 'Default maps app');

      final dialog = find.byType(SimpleDialog);
      expect(find.descendant(of: dialog, matching: find.text('Waze')), findsOneWidget);
      expect(find.descendant(of: dialog, matching: find.text('Google Maps')), findsNothing);
    });

    testWidgets('picking an app saves it', (tester) async {
      final app = await _pumpDriving(tester);

      await _tapText(tester, 'Default maps app');
      await tester.tap(find.descendant(of: find.byType(SimpleDialog), matching: find.text('Waze')));
      await tester.pumpAndSettle();

      expect(find.byType(SimpleDialog), findsNothing);
      expect(app.generalSettingsCubit.state.mapsApp, MapsApp.waze);
      verify(
        () => app.repository.saveGeneral(const GeneralSettings(mapsApp: MapsApp.waze)),
      ).called(1);
    });

    testWidgets('with no maps app installed it says so', (tester) async {
      await _pumpDriving(tester, installed: const {});

      await _tapText(tester, 'Default maps app');

      expect(find.textContaining('No maps app found'), findsOneWidget);
    });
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
          await _pumpDriving(
            tester,
            size: screen.value,
            stored: AppSettings(theme: theme.value),
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(DrivingPane), findsOneWidget);
        });
      }
    }
  });
}
