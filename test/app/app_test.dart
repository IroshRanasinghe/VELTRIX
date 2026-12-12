import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/app/theme/app_colors.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/dashboard/presentation/pages/home_dashboard_page.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../helpers/pump_app.dart';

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
