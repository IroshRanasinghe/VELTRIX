import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/features/dashboard/domain/entities/location_fix.dart';
import 'package:veltrix/features/places/domain/entities/saved_place.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';

import '../../helpers/dashboard_fakes.dart';
import '../../helpers/places_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';

const _privacy =
    "Addresses stay on this unit. They're sent to your maps app only when you start a route.";

Future<TestApp> _pump(
  WidgetTester tester, {
  Map<PlaceSlot, SavedPlace> places = const {},
  FakePlacesRepository? repository,
  Size size = const Size(1280, 720),
}) async {
  setMediaScreen(tester, size);
  final app = TestApp(places: repository ?? FakePlacesRepository(places));
  await app.pump(tester, initialLocation: SettingsGroup.places.path);
  return app;
}

const _home = {PlaceSlot.home: SavedPlace(PlaceSlot.home, 'No. 24, Main Street')};

void main() {
  tearDown(getIt.reset);

  testWidgets('places pane shows set and not-set states', (tester) async {
    await _pump(tester, places: _home);
    expect(find.text('No. 24, Main Street'), findsOneWidget);
    expect(find.text('SET'), findsOneWidget);
    expect(find.text('NOT SET'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(find.text('Use current location'), findsOneWidget);
    expect(find.text('Add address'), findsOneWidget);
    expect(find.text('Add an address so “Work” works in one tap.'), findsOneWidget);
    expect(find.text(_privacy), findsOneWidget);
  });

  testWidgets('address editing works while moving', (tester) async {
    final app = await _pump(tester, places: _home);
    await startMoving(tester, app);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  12 Lake Road ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('12 Lake Road'), findsOneWidget);
  });

  testWidgets('a blank address is rejected with a message', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Add address').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an address'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('Use current location is disabled without a fix, then saves the fix', (tester) async {
    final app = await _pump(tester, places: _home);
    final button = find.widgetWithText(FilledButton, 'Use current location');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    app.locationRepository.emit(
      fixAt(DateTime.utc(2026, 12, 12), latitude: 6.92712, longitude: 79.86123),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('6.92712, 79.86123'), findsOneWidget);
  });

  testWidgets('Use current location is off when location is not available, even after a fix', (
    tester,
  ) async {
    setMediaScreen(tester, const Size(1280, 720));
    final app = TestApp(
      places: FakePlacesRepository(_home),
      location: LocationAvailability.serviceDisabled,
    );
    await app.pump(tester, initialLocation: SettingsGroup.places.path);
    app.locationRepository.emit(fixAt(DateTime.utc(2026, 12, 12)));
    await tester.pump();
    final button = find.widgetWithText(FilledButton, 'Use current location');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
  });

  testWidgets('a failed Use current location save shows a message', (tester) async {
    final repo = FakePlacesRepository(_home);
    final app = await _pump(tester, repository: repo);
    app.locationRepository.emit(fixAt(DateTime.utc(2026, 12, 12)));
    await tester.pump();
    await tester.pump();
    repo.failWrites = true;
    await tester.tap(find.text('Use current location'));
    await tester.pumpAndSettle();
    expect(find.text('Local storage error'), findsOneWidget);
    expect(find.text('No. 24, Main Street'), findsOneWidget);
  });

  testWidgets('a failed Remove keeps the dialog open with the error', (tester) async {
    final repo = FakePlacesRepository(_home);
    await _pump(tester, repository: repo);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    repo.failWrites = true;
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Local storage error'), findsOneWidget);
  });

  testWidgets('a failed Save keeps the dialog open with an error', (tester) async {
    final repo = FakePlacesRepository(_home);
    await _pump(tester, repository: repo);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    repo.failWrites = true;
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Could not save'), findsOneWidget);
  });

  testWidgets('Home buttons share one row at 1280x720', (tester) async {
    await _pump(tester, places: _home);
    final change = tester.getTopLeft(find.widgetWithText(FilledButton, 'Change'));
    final current = tester.getTopLeft(find.widgetWithText(FilledButton, 'Use current location'));
    expect(current.dy, change.dy);
    expect(current.dx, greaterThan(change.dx));
  });

  group('fits every screen', () {
    for (final entry in mediaScreens.entries) {
      testWidgets(entry.key, (tester) async {
        await _pump(tester, places: _home, size: entry.value);
        expect(find.text(_privacy), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('fits at 1.3x text in the light theme', (tester) async {
    setMediaScreen(tester, const Size(1280, 720));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = TestApp(places: FakePlacesRepository(_home));
    await app.pump(tester, initialLocation: SettingsGroup.places.path);
    expect(tester.takeException(), isNull);
  });
}
