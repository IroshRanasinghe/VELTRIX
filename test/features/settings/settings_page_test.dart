import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/app/theme/app_colors.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/settings/presentation/widgets/settings_shell.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';

/// The three styles the app renders: two night styles and Daylight.
const _themes = {
  'Midnight': (
    prefs: ThemePreferences(dayNight: DayNightMode.alwaysNight),
    brightness: Brightness.dark,
  ),
  'Graphite': (
    prefs: ThemePreferences(dayNight: DayNightMode.alwaysNight, mode: AppThemeMode.dark),
    brightness: Brightness.dark,
  ),
  'Daylight': (
    prefs: ThemePreferences(dayNight: DayNightMode.alwaysDay),
    brightness: Brightness.light,
  ),
};

Color _surfaceOf(String theme) => switch (theme) {
  'Midnight' => AppColors.automotive.surface,
  'Graphite' => AppColors.dark.surface,
  _ => AppColors.light.surface,
};

ThemeData _activeTheme(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first));

Finder _groupTile(SettingsGroup group) => find.byKey(ValueKey('settings-group-${group.name}'));

Finder _pane(SettingsGroup group) => find.byKey(ValueKey('settings-pane-${group.name}'));

void main() {
  tearDown(getIt.reset);

  test('every group has its own deep-linkable path', () {
    expect(SettingsGroup.values.map((g) => g.path), [
      '/settings/appearance',
      '/settings/driving',
      '/settings/my-vehicle',
      '/settings/places',
      '/settings/about',
    ]);
    expect(SettingsGroup.values.map((g) => g.label), [
      'Appearance',
      'Driving',
      'My vehicle',
      'Places',
      'About',
    ]);
  });

  testWidgets('wide settings shows group list and Appearance pane at 1280x720', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await TestApp().pump(tester, initialLocation: AppRoutes.settings);

    expect(find.byType(SettingsGroupList), findsOneWidget);
    expect(tester.getSize(find.byType(SettingsGroupList)).width, SettingsShell.groupListWidth);
    for (final group in SettingsGroup.values) {
      expect(_groupTile(group), findsOneWidget);
    }
    expect(_pane(SettingsGroup.appearance), findsOneWidget);
    // The pane header names the selected group.
    expect(find.text('Settings'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(SettingsHeader), matching: find.text('Appearance')),
      findsOneWidget,
    );
    // Every group tile is a real touch target.
    for (final group in SettingsGroup.values) {
      expect(tester.getSize(_groupTile(group)).height, greaterThanOrEqualTo(56));
    }
  });

  testWidgets('header and rail use the mockup type and Daylight selection', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await TestApp(
      stored: const AppSettings(theme: ThemePreferences(dayNight: DayNightMode.alwaysDay)),
    ).pump(tester, initialLocation: AppRoutes.settings);

    expect(tester.widget<Text>(find.text('Settings')).style?.fontSize, 20);
    // Rail labels are regular weight, the selected one too.
    for (final group in SettingsGroup.values) {
      final label = find.descendant(of: _groupTile(group), matching: find.text(group.label));
      expect(tester.widget<Text>(label).style?.fontWeight, FontWeight.w400, reason: group.name);
    }
    // The selected row is Ion at 12% by day (mockup `--ion2`).
    final scheme = Theme.of(tester.element(_groupTile(SettingsGroup.appearance))).colorScheme;
    final material = tester.widget<Material>(
      find
          .descendant(of: _groupTile(SettingsGroup.appearance), matching: find.byType(Material))
          .first,
    );
    expect(material.color, scheme.primary.withValues(alpha: 0.12));
  });

  testWidgets('tapping Driving shows the driving pane and updates the URL to /settings/driving', (
    tester,
  ) async {
    setMediaScreen(tester, const Size(1280, 720));
    final router = await TestApp().pump(tester, initialLocation: AppRoutes.settings);

    await tester.tap(_groupTile(SettingsGroup.driving));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, '/settings/driving');
    expect(_pane(SettingsGroup.driving), findsOneWidget);
    expect(_pane(SettingsGroup.appearance), findsNothing);
    // Still two panes: the list stays next to the selection.
    expect(find.byType(SettingsGroupList), findsOneWidget);
  });

  testWidgets('wide group switches do not pile up history: Back returns Home', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final router = await TestApp().pump(tester, initialLocation: AppRoutes.home);
    unawaited(router.push(AppRoutes.settings));
    await tester.pumpAndSettle();
    await tester.tap(_groupTile(SettingsGroup.driving));
    await tester.pumpAndSettle();
    await tester.tap(_groupTile(SettingsGroup.about));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, SettingsGroup.about.path);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home);
  });

  testWidgets('a group path deep-links to its pane in the wide layout', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    await TestApp().pump(tester, initialLocation: SettingsGroup.about.path);
    expect(find.byType(SettingsGroupList), findsOneWidget);
    expect(_pane(SettingsGroup.about), findsOneWidget);
  });

  testWidgets('phone shows list then pushes a group', (tester) async {
    setMediaScreen(tester, const Size(390, 844));
    final router = await TestApp().pump(tester, initialLocation: AppRoutes.settings);

    expect(find.byType(SettingsGroupList), findsOneWidget);
    for (final group in SettingsGroup.values) {
      expect(_pane(group), findsNothing);
    }

    await tester.tap(_groupTile(SettingsGroup.myVehicle));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/settings/my-vehicle');
    expect(_pane(SettingsGroup.myVehicle), findsOneWidget);
    expect(find.byType(SettingsGroupList), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.settings);
    expect(find.byType(SettingsGroupList), findsOneWidget);
  });

  testWidgets('phone deep link to a group goes back to the list', (tester) async {
    setMediaScreen(tester, const Size(390, 844));
    final router = await TestApp().pump(tester, initialLocation: SettingsGroup.driving.path);
    expect(_pane(SettingsGroup.driving), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.settings);
    expect(find.byType(SettingsGroupList), findsOneWidget);
  });

  testWidgets('the old customization route is gone', (tester) async {
    expect(FeatureDestination.values.map((d) => d.name), isNot(contains('customization')));
  });

  group('settings fits every screen', () {
    for (final MapEntry(key: theme, value: style) in _themes.entries) {
      for (final MapEntry(key: name, value: size) in mediaScreens.entries) {
        testWidgets('$theme on $name', (tester) async {
          setMediaScreen(tester, size);
          final app = TestApp(stored: AppSettings(theme: style.prefs));
          final router = await app.pump(tester, initialLocation: AppRoutes.settings);
          expect(tester.takeException(), isNull);
          expect(_activeTheme(tester).brightness, style.brightness);
          expect(_activeTheme(tester).scaffoldBackgroundColor, _surfaceOf(theme));

          // A group pane too (the only view on portrait).
          router.go(SettingsGroup.driving.path);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(_pane(SettingsGroup.driving), findsOneWidget);
        });
      }
    }

    for (final MapEntry(key: name, value: size) in {
      'head unit 800x480': const Size(800, 480),
      'head unit 1280x480': const Size(1280, 480),
      'phone landscape 844x390': const Size(844, 390),
      'small phone 375x667': const Size(375, 667),
    }.entries) {
      testWidgets('1.3x text, moving, on $name', (tester) async {
        setMediaScreen(tester, size);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final app = TestApp();
        await app.pump(tester, initialLocation: SettingsGroup.appearance.path);
        await _startMoving(tester, app);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('moving does not lock settings', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = TestApp();
    await app.pump(tester, initialLocation: AppRoutes.settings);

    await _startMoving(tester, app);

    expect(find.text('Some settings are locked while you drive'), findsNothing);
    expect(find.text('Moving'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Locked while driving')), findsNothing);
  });
}

Future<void> _startMoving(WidgetTester tester, TestApp app) async {
  app.locationRepository.emit(
    LocationFix(
      latitude: 6.9,
      longitude: 79.8,
      // Now: the driving state ages a speed by its fix's own time.
      timestamp: DateTime.now(),
      speedMps: 15,
    ),
  );
  await tester.pump();
  await tester.pump();
  expect(app.drivingStateCubit.state.moving, isTrue);
}
