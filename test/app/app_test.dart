import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/app/theme/app_colors.dart';
import 'package:veltrix/app/theme/app_theme.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/platform/platform_capabilities.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/dashboard/presentation/pages/home_dashboard_page.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/bloc/day_night_cubit.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../helpers/pump_app.dart';
import '../helpers/vehicle_fakes.dart';

ThemeData _activeTheme(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first));

void main() {
  tearDown(getIt.reset);

  group('Application initialization', () {
    testWidgets('first frame uses the automotive default theme', (tester) async {
      final app = TestApp();
      await app.pump(tester, initialLocation: AppRoutes.settings);
      expect(_activeTheme(tester).scaffoldBackgroundColor, AppColors.automotive.surface);
    });

    testWidgets('startup applies persisted theme and lands on the entry route', (tester) async {
      final app = TestApp(
        stored: const AppSettings(
          theme: ThemePreferences(
            dayNight: DayNightMode.alwaysDay,
            accent: AccentColorOption.green,
          ),
        ),
      );
      await app.pump(tester);

      expect(find.byType(HomeDashboardPage), findsOneWidget);
      expect(app.themeCubit.state.dayNight, DayNightMode.alwaysDay);
      expect(_activeTheme(tester).brightness, Brightness.light);
      // Once by startup (theme), once by the dashboard (layout, favorites, units).
      verify(app.repository.load).called(2);
    });

    testWidgets('changing theme in settings updates the app and persists', (tester) async {
      final app = TestApp();
      await app.pump(tester, initialLocation: AppRoutes.settings);

      await tester.tap(find.text(DayNightMode.alwaysDay.label));
      await tester.pumpAndSettle();

      expect(_activeTheme(tester).brightness, Brightness.light);
      verify(() => app.repository.saveTheme(any())).called(1);
    });
  });

  group('Day/night and Match my car', () {
    const red = 0xFFC8151E;
    const redCar = VehicleProfile(makeId: 'toyota', modelId: 'raize', year: 2022, customArgb: red);

    testWidgets('auto with no fix shows the day theme at noon by the clock', (tester) async {
      final app = TestApp(
        location: LocationAvailability.denied,
        now: () => DateTime.utc(2026, 6, 21, 12),
      );
      // Day/night decides once startup has loaded the stored preferences.
      await app.pump(tester);
      expect(app.dayNightCubit.state.basis, DayNightBasis.clockFallback);
      expect(_activeTheme(tester).brightness, Brightness.light);
    });

    testWidgets('auto at night keeps the chosen night style', (tester) async {
      final app = TestApp(
        stored: const AppSettings(theme: ThemePreferences(mode: AppThemeMode.dark)),
      );
      // Stored preferences load on the startup route.
      await app.pump(tester);
      expect(_activeTheme(tester).scaffoldBackgroundColor, AppColors.dark.surface);
    });

    testWidgets('match my car uses a saved colourful paint as the accent', (tester) async {
      final app = TestApp(
        stored: const AppSettings(theme: ThemePreferences(matchVehicle: true)),
        vehicleProfiles: FakeVehicleProfileRepository(redCar),
      );
      // Stored preferences load on the startup route.
      await app.pump(tester);
      // At night the paint is lifted until it reads on the surface (4.5:1).
      final theme = _activeTheme(tester);
      expect(
        theme.colorScheme.primary,
        AppTheme.readableOn(const Color(red), theme.scaffoldBackgroundColor),
      );
    });

    testWidgets('match my car with a neutral paint uses Ion', (tester) async {
      final app = TestApp(
        stored: const AppSettings(
          theme: ThemePreferences(matchVehicle: true, accent: AccentColorOption.green),
        ),
        vehicleProfiles: FakeVehicleProfileRepository(
          const VehicleProfile(
            makeId: 'toyota',
            modelId: 'raize',
            year: 2022,
            customArgb: 0xFF80858C,
          ),
        ),
      );
      // Stored preferences load on the startup route.
      await app.pump(tester);
      expect(_activeTheme(tester).colorScheme.primary, Color(AccentColorOption.cyan.argb));
    });

    testWidgets('without match my car the chosen accent applies', (tester) async {
      final app = TestApp(
        stored: const AppSettings(theme: ThemePreferences(accent: AccentColorOption.green)),
        vehicleProfiles: FakeVehicleProfileRepository(redCar),
      );
      // Stored preferences load on the startup route.
      await app.pump(tester);
      expect(_activeTheme(tester).colorScheme.primary, Color(AccentColorOption.green.argb));
    });

    testWidgets('a Garage save updates the accent app-wide', (tester) async {
      final app = TestApp(stored: const AppSettings(theme: ThemePreferences(matchVehicle: true)));
      await app.pump(tester);
      expect(_activeTheme(tester).colorScheme.primary, Color(AccentColorOption.cyan.argb));

      await app.vehicleProfileRepository.save(redCar);
      await tester.pumpAndSettle();

      // At night the paint is lifted until it reads on the surface (4.5:1).
      final theme = _activeTheme(tester);
      expect(
        theme.colorScheme.primary,
        AppTheme.readableOn(const Color(red), theme.scaffoldBackgroundColor),
      );
    });
  });

  group('Full screen', () {
    List<Object?> recordSystemUiModes(WidgetTester tester) {
      final modes = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        call,
      ) async {
        if (call.method == 'SystemChrome.setEnabledSystemUIMode') modes.add(call.arguments);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      return modes;
    }

    testWidgets('on Android it hides the system bars, and shows them when turned off', (
      tester,
    ) async {
      final modes = recordSystemUiModes(tester);
      final app = TestApp();
      await app.pump(tester, initialLocation: AppRoutes.settings);
      expect(modes.last, SystemUiMode.immersiveSticky.toString());

      await app.uiPreferencesCubit.setFullScreen(false);
      await tester.pumpAndSettle();
      expect(modes.last, SystemUiMode.edgeToEdge.toString());
    });

    testWidgets('a stored off value shows the system bars after startup', (tester) async {
      final modes = recordSystemUiModes(tester);
      await TestApp(stored: const AppSettings(ui: UiPreferences(fullScreen: false))).pump(tester);
      // Never the default's immersive mode first: no flash before prefs load.
      expect(modes, [SystemUiMode.edgeToEdge.toString()]);
    });

    testWidgets('the default (on) hides the bars once startup has loaded it', (tester) async {
      final modes = recordSystemUiModes(tester);
      await TestApp().pump(tester);
      expect(modes, [SystemUiMode.immersiveSticky.toString()]);
    });

    testWidgets('desktop never touches the system UI mode', (tester) async {
      final modes = recordSystemUiModes(tester);
      final app = TestApp(platform: const PlatformCapabilities(platform: TargetPlatform.macOS));
      await app.pump(tester, initialLocation: AppRoutes.settings);
      await app.uiPreferencesCubit.setFullScreen(false);
      await tester.pumpAndSettle();
      expect(modes, isEmpty);
    });
  });

  group('Responsive layouts render without overflow', () {
    const sizes = {
      'phone portrait': Size(390, 844),
      'phone landscape': Size(844, 390),
      'tablet': Size(1024, 1366),
      'head unit 1280x480': Size(1280, 480),
      'head unit 1024x600': Size(1024, 600),
      'desktop 1920x1080': Size(1920, 1080),
      '32" monitor 2560x1440': Size(2560, 1440),
    };

    for (final MapEntry(key: name, value: size) in sizes.entries) {
      testWidgets(name, (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await TestApp().pump(tester);

        expect(find.byType(HomeDashboardPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
