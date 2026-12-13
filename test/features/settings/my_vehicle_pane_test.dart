import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/settings/domain/entities/app_settings.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';
import 'package:veltrix/features/settings/presentation/widgets/panes/my_vehicle_pane.dart';
import 'package:veltrix/features/settings/presentation/widgets/settings_rows.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/features/vehicle/presentation/widgets/vehicle_artwork.dart';
import 'package:veltrix/shared/components/hero_surface.dart';
import 'package:veltrix/shared/models/theme_options.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';
import '../../helpers/vehicle_fakes.dart';

/// Toyota Aqua in Gray Metallic, gloss: the car of mockup 20.
const _aqua = VehicleProfile(
  makeId: 'toyota',
  modelId: 'aqua',
  year: 2013,
  variantId: 'hybrid',
  paintId: 'gray-metallic',
);

Future<(TestApp, GoRouter)> _pumpMyVehicle(
  WidgetTester tester, {
  VehicleProfile? vehicle,
  AppSettings stored = const AppSettings(),
  Size size = const Size(1280, 720),
}) async {
  setMediaScreen(tester, size);
  final app = TestApp(stored: stored, vehicleProfiles: FakeVehicleProfileRepository(vehicle));
  final router = await app.pump(tester, initialLocation: SettingsGroup.myVehicle.path);
  return (app, router);
}

void main() {
  tearDown(getIt.reset);

  testWidgets('my vehicle card shows saved car and opens garage', (tester) async {
    final (_, router) = await _pumpMyVehicle(tester, vehicle: _aqua);

    expect(find.byType(MyVehiclePane), findsOneWidget);
    expect(find.text('YOUR CAR'), findsOneWidget);
    expect(find.textContaining('Toyota Aqua', findRichText: true), findsOneWidget);
    expect(find.textContaining('2011–2014', findRichText: true), findsOneWidget);
    expect(find.text('Gray Metallic · Gloss'), findsOneWidget);
    expect(find.text('Set up your car'), findsNothing);

    final button = find.text('Open Garage');
    expect(
      tester.getSize(find.ancestor(of: button, matching: find.byType(InkWell)).first).height,
      greaterThanOrEqualTo(56),
    );
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.byType(MyVehiclePane), findsNothing);
    expect(router.state.uri.path, FeatureDestination.vehicle.path);
  });

  testWidgets('car card follows mockup 20: dot pill, accent wash, faint car shadow', (
    tester,
  ) async {
    await _pumpMyVehicle(tester, vehicle: _aqua);

    final pill = find.byKey(const ValueKey('open-garage'));
    expect(find.descendant(of: pill, matching: find.byType(SettingsPillDot)), findsOneWidget);
    expect(find.descendant(of: pill, matching: find.byType(Icon)), findsNothing);
    expect(tester.widget<SettingsPillButton>(pill).prominent, isTrue);

    final card = tester.widget<HeroSurface>(
      find.ancestor(of: find.text('YOUR CAR'), matching: find.byType(HeroSurface)),
    );
    expect(card.accentWash, isTrue);

    final art = tester.widget<VehicleArtwork>(find.byType(VehicleArtwork).first);
    expect(art.dropShadowOpacity, lessThan(VehicleArtwork.defaultDropShadowOpacity));
  });

  testWidgets('no vehicle shows set-up prompt', (tester) async {
    await _pumpMyVehicle(tester);

    expect(find.text('Set up your car'), findsOneWidget);
    expect(find.text('Open Garage'), findsOneWidget);
    expect(find.text('Gray Metallic · Gloss'), findsNothing);
  });

  testWidgets('settings header shows the real app version', (tester) async {
    await _pumpMyVehicle(tester);
    expect(find.text('VELTRIX 1.0'), findsOneWidget);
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
        for (final vehicle in [_aqua, null]) {
          final label = vehicle == null ? 'no car' : 'saved car';
          testWidgets('${theme.key} on ${screen.key}, $label, at 1.3x text', (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = 1.3;
            addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
            await _pumpMyVehicle(
              tester,
              vehicle: vehicle,
              size: screen.value,
              stored: AppSettings(theme: theme.value),
            );
            expect(tester.takeException(), isNull);
            expect(find.byType(MyVehiclePane), findsOneWidget);
          });
        }
      }
    }
  });
}
