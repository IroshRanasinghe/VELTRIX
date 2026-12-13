import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/constants/app_constants.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/about_cubit.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/settings/presentation/widgets/panes/about_pane.dart';
import 'package:veltrix/features/settings/presentation/widgets/settings_rows.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/shared/components/hero_surface.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';
import '../../helpers/vehicle_fakes.dart';

const _aqua = VehicleProfile(
  makeId: 'toyota',
  modelId: 'aqua',
  year: 2013,
  variantId: 'hybrid',
  paintId: 'gray-metallic',
);

Future<TestApp> _pumpAbout(
  WidgetTester tester, {
  AppSettings stored = const AppSettings(),
  Size size = const Size(1280, 720),
  FakeVehicleProfileRepository? vehicles,
  PlatformCapabilities platform = const PlatformCapabilities(platform: TargetPlatform.android),
}) async {
  setMediaScreen(tester, size);
  final app = TestApp(
    stored: stored,
    vehicleProfiles: vehicles ?? FakeVehicleProfileRepository(_aqua),
    platform: platform,
  );
  await app.pump(tester, initialLocation: SettingsGroup.about.path);
  return app;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(getIt.reset);

  test('version matches pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*(\S+)\+(\d+)\s*$', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml has no "version: x.y.z+n" line');
    expect(AppConstants.appVersion, match!.group(1));
    expect(AppConstants.buildNumber, int.parse(match.group(2)!));
  });

  testWidgets('shows the wordmark, version and platform', (tester) async {
    await _pumpAbout(tester);

    expect(find.byType(AboutPane), findsOneWidget);
    expect(find.text('VELTRIX'), findsOneWidget);
    expect(find.text('Version 1.0.0 (build 100) · Android'), findsOneWidget);
    // Not in phase 1: no fake update, what's-new or feedback controls.
    expect(find.text('Check for updates'), findsNothing);
    expect(find.text("What's new"), findsNothing);
    expect(find.text('Send feedback'), findsNothing);
  });

  testWidgets('version card, rows and reset card sit 16 dp apart (mockup 23)', (tester) async {
    await _pumpAbout(tester);
    final card = tester.getRect(find.byType(HeroSurface));
    final row = tester.getRect(find.byType(SettingsNavRow).first);
    final reset = tester.getRect(
      find.ancestor(of: find.text('Reset all settings'), matching: find.byType(DecoratedBox)).first,
    );
    expect(row.top - card.bottom, 16);
    expect(reset.top - row.bottom, 16);
    // Mockup 23: the Reset heading is semi-bold, not bold.
    expect(tester.widget<Text>(find.text('Reset all settings')).style?.fontWeight, FontWeight.w600);
  });

  testWidgets('names the real platform on desktop', (tester) async {
    await _pumpAbout(tester, platform: const PlatformCapabilities(platform: TargetPlatform.macOS));
    expect(find.text('Version 1.0.0 (build 100) · macOS'), findsOneWidget);
  });

  testWidgets('open-source licences opens the licence page', (tester) async {
    await _pumpAbout(tester);
    await _tap(tester, find.text('Open-source licences'));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('privacy opens the stored-on-this-unit sheet', (tester) async {
    await _pumpAbout(tester);
    await _tap(tester, find.text('Privacy'));

    expect(find.text('STORED ON THIS UNIT'), findsOneWidget);
    expect(find.textContaining('Nothing stored here is uploaded'), findsOneWidget);
  });

  testWidgets('reset asks for confirmation and keeps the car by default', (tester) async {
    final vehicles = FakeVehicleProfileRepository(_aqua);
    final app = await _pumpAbout(tester, vehicles: vehicles);

    await _tap(tester, find.text('Reset…'));
    expect(find.byType(AlertDialog), findsOneWidget);
    final forget = find.byType(CheckboxListTile);
    expect(tester.widget<CheckboxListTile>(forget).value, isFalse);
    expect(find.text('Also forget my car'), findsOneWidget);

    // Cancel does nothing.
    await _tap(tester, find.text('Cancel'));
    verifyNever(app.repository.reset);

    await _tap(tester, find.text('Reset…'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Reset'));

    verify(app.repository.reset).called(1);
    expect(vehicles.clears, 0);
    expect(app.myVehicleCubit.state.vehicle, isNotNull);
    expect(find.text('Settings reset'), findsOneWidget);
  });

  testWidgets('reset with forget-car also clears the vehicle', (tester) async {
    final vehicles = FakeVehicleProfileRepository(
      const VehicleProfile(
        makeId: 'toyota',
        modelId: 'aqua',
        year: 2013,
        variantId: 'hybrid',
        paintId: 'gray-metallic',
        photoPath: '/tmp/car.jpg',
      ),
    );
    final app = await _pumpAbout(tester, vehicles: vehicles);

    await _tap(tester, find.text('Reset…'));
    await _tap(tester, find.text('Also forget my car'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Reset'));

    verify(app.repository.reset).called(1);
    expect(vehicles.clears, 1);
    expect(app.vehiclePhotoRepository.discarded, ['/tmp/car.jpg']);
    expect(app.myVehicleCubit.state.vehicle, isNull);
  });

  testWidgets('reset returns the live app to defaults', (tester) async {
    final app = await _pumpAbout(
      tester,
      stored: const AppSettings(
        theme: ThemePreferences(dayNight: DayNightMode.alwaysDay, accent: AccentColorOption.purple),
        ui: UiPreferences(motion: MotionLevel.off),
        general: GeneralSettings(units: UnitSystem.imperial),
      ),
    );

    await _tap(tester, find.text('Reset…'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Reset'));

    expect(app.themeCubit.state, const ThemePreferences());
    expect(app.uiPreferencesCubit.state, const UiPreferences());
    expect(app.generalSettingsCubit.state, const GeneralSettings());
  });

  testWidgets('a reset that finishes after the pane closed still reaches the live app', (
    tester,
  ) async {
    final app = TestApp(
      stored: const AppSettings(
        theme: ThemePreferences(accent: AccentColorOption.purple),
        general: GeneralSettings(units: UnitSystem.imperial),
      ),
    );
    setMediaScreen(tester, const Size(1280, 720));
    final storage = Completer<Result<void>>();
    when(app.repository.reset).thenAnswer((_) => storage.future);
    final router = await app.pump(tester, initialLocation: SettingsGroup.about.path);

    await _tap(tester, find.text('Reset…'));
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pump();
    router.go(SettingsGroup.appearance.path);
    await tester.pumpAndSettle();
    expect(find.byType(AboutPane), findsNothing);

    storage.complete(const Success(null));
    await tester.pumpAndSettle();

    expect(app.themeCubit.state, const ThemePreferences());
    expect(app.generalSettingsCubit.state, const GeneralSettings());
  });

  testWidgets('a failed reset says so and keeps the current settings', (tester) async {
    final app = TestApp(
      stored: const AppSettings(general: GeneralSettings(units: UnitSystem.imperial)),
    );
    setMediaScreen(tester, const Size(1280, 720));
    when(app.repository.reset).thenAnswer((_) async => const Failed(StorageFailure()));
    await app.pump(tester, initialLocation: SettingsGroup.about.path);

    await _tap(tester, find.text('Reset…'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Reset'));

    expect(find.text("Couldn't reset settings. Try again."), findsOneWidget);
    expect(app.generalSettingsCubit.state.units, UnitSystem.imperial);
  });

  group('AboutCubit', () {
    AboutCubit build(MockSettingsRepository settings, FakeVehicleProfileRepository vehicles) =>
        AboutCubit(
          settings,
          vehicles,
          FakeVehiclePhotoRepository(),
          const PlatformCapabilities(platform: TargetPlatform.linux),
        );

    test('names the platform', () {
      final cubit = build(MockSettingsRepository(), FakeVehicleProfileRepository());
      expect(cubit.state.platformName, 'Linux');
    });

    test('a car that cannot be forgotten still reports the settings reset', () async {
      final settings = MockSettingsRepository();
      when(settings.reset).thenAnswer((_) async => const Success(null));
      final vehicles = FakeVehicleProfileRepository(_aqua)..failWrites = true;
      final cubit = build(settings, vehicles);

      await cubit.resetAll(forgetCar: true);

      expect(cubit.state.reset, ResetStatus.done);
      expect(cubit.state.carNotForgotten, isTrue);
    });

    test('closing during a reset still finishes it and reports done', () async {
      final settings = MockSettingsRepository();
      final storage = Completer<Result<void>>();
      when(settings.reset).thenAnswer((_) => storage.future);
      final vehicles = FakeVehicleProfileRepository(_aqua);
      final cubit = build(settings, vehicles);

      final outcome = cubit.resetAll(forgetCar: true);
      await cubit.close();
      storage.complete(const Success(null));

      expect(await outcome, ResetStatus.done);
      expect(vehicles.clears, 1);
    });

    test('a failed settings reset leaves the car alone', () async {
      final settings = MockSettingsRepository();
      when(settings.reset).thenAnswer((_) async => const Failed(StorageFailure()));
      final vehicles = FakeVehicleProfileRepository(_aqua);
      final cubit = build(settings, vehicles);

      await cubit.resetAll(forgetCar: true);

      expect(cubit.state.reset, ResetStatus.failed);
      expect(vehicles.clears, 0);
      cubit.acknowledge();
      expect(cubit.state.reset, ResetStatus.idle);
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
          await _pumpAbout(
            tester,
            size: screen.value,
            stored: AppSettings(theme: theme.value),
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(AboutPane), findsOneWidget);

          await _tap(tester, find.text('Reset…'));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
