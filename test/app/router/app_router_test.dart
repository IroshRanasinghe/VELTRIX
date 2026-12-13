import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/app/router/app_router.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/connectivity/presentation/pages/gps_status_page.dart';
import 'package:veltrix/features/connectivity/presentation/pages/status_page.dart';
import 'package:veltrix/features/dashboard/presentation/pages/home_dashboard_page.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/cards/favorites_card.dart';
import 'package:veltrix/features/media/presentation/pages/media_center_page.dart';
import 'package:veltrix/features/settings/presentation/pages/settings_page.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/shared/widgets/placeholder_page.dart';

import '../../helpers/pump_app.dart';

void main() {
  tearDown(getIt.reset);

  testWidgets('initial route is startup, which hands over to the entry route', (tester) async {
    final router = await TestApp().pump(tester);
    expect(router.state.uri.path, AppRoutes.home);
    expect(find.byType(HomeDashboardPage), findsOneWidget);
  });

  testWidgets('settings route renders the settings page', (tester) async {
    await TestApp().pump(tester, initialLocation: AppRoutes.settings);
    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('every settings group has a route', (tester) async {
    final router = await TestApp().pump(tester, initialLocation: AppRoutes.settings);
    for (final group in SettingsGroup.values) {
      router.go(group.path);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, group.path);
      expect(tester.widget<SettingsPage>(find.byType(SettingsPage)).group, group);
    }
  });

  testWidgets('customization folds into Settings › Appearance', (tester) async {
    await TestApp().pump(tester, initialLocation: '/customization');
    expect(find.text('Not found'), findsWidgets);
  });

  testWidgets('media route renders the Media Center', (tester) async {
    await TestApp().pump(tester, initialLocation: FeatureDestination.media.path);
    expect(find.byType(MediaCenterPage), findsOneWidget);
    expect(find.byType(PlaceholderPage), findsNothing);
  });

  testWidgets('connectivity route renders Status, and its GPS page has a route', (tester) async {
    final router = await TestApp().pump(
      tester,
      initialLocation: FeatureDestination.connectivity.path,
    );
    expect(find.byType(StatusPage), findsOneWidget);
    expect(find.byType(PlaceholderPage), findsNothing);

    router.go(AppRoutes.gpsStatus);
    await tester.pumpAndSettle();
    expect(find.byType(GpsStatusPage), findsOneWidget);
  });

  testWidgets('every module not built yet has a placeholder route', (tester) async {
    final router = await TestApp().pump(tester, initialLocation: AppRoutes.home);
    for (final destination in FeatureDestination.values) {
      if (implementedModules.contains(destination)) continue;
      router.go(destination.path);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(PlaceholderPage, destination.label),
        findsWidgets,
        reason: destination.path,
      );
    }
  });

  testWidgets('route paths are unique', (tester) async {
    final paths = [
      AppRoutes.startup,
      AppRoutes.home,
      AppRoutes.settings,
      AppRoutes.gpsStatus,
      ...SettingsGroup.values.map((g) => g.path),
      ...FeatureDestination.values.map((d) => d.path),
    ];
    expect(paths.toSet().length, paths.length);
  });

  testWidgets('unknown routes show the not-found page', (tester) async {
    await TestApp().pump(tester, initialLocation: '/does-not-exist');
    expect(find.text('Not found'), findsWidgets);
  });

  testWidgets('tapping a favorite shortcut pushes its route and back returns home', (tester) async {
    // A portrait tablet: wide Home has no tile area (mockup 02).
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = await TestApp().pump(tester, initialLocation: AppRoutes.home);
    // The favorites tile (the bottom bar shows the same module too).
    await tester.tap(
      find.descendant(
        of: find.byType(FavoritesCard),
        matching: find.text(FeatureDestination.media.label),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.state.uri.path, FeatureDestination.media.path);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home);
  });
}
