import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/router/app_routes.dart';
import 'package:veltrix/core/constants/storage_keys.dart';
import 'package:veltrix/core/di/injection.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/storage/shared_preferences_key_value_store.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/dashboard/presentation/widgets/hero/destination_bar.dart';
import 'package:veltrix/features/navigation/domain/maps_launcher.dart';
import 'package:veltrix/features/places/data/local_places_repository.dart';
import 'package:veltrix/features/places/domain/entities/saved_place.dart';
import 'package:veltrix/features/settings/presentation/settings_routes.dart';

import '../../helpers/mocks.dart';
import '../../helpers/navigation_fakes.dart';
import '../../helpers/places_fakes.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/screens.dart';

Future<(SharedPreferencesKeyValueStore, LocalPlacesRepository, MockAppLogger)> _make([
  Map<String, Object> data = const {},
]) async {
  final store = SharedPreferencesKeyValueStore(await inMemoryPreferences(data));
  final logger = MockAppLogger();
  return (store, LocalPlacesRepository(store, logger), logger);
}

void main() {
  test('saves and watches home', () async {
    final (_, repo, _) = await _make();
    final seen = <Map<PlaceSlot, SavedPlace>>[];
    final sub = repo.watch().listen(seen.add);
    await Future<void>.delayed(Duration.zero);

    final result = await repo.save(const SavedPlace(PlaceSlot.home, '  No. 24, Main Street  '));
    await Future<void>.delayed(Duration.zero);

    expect(result, isA<Success<void>>());
    expect(seen.first, isEmpty);
    expect(seen.last, {PlaceSlot.home: const SavedPlace(PlaceSlot.home, 'No. 24, Main Street')});
    await sub.cancel();
  });

  test('saving work keeps home, and clear removes only that place', () async {
    final (_, repo, _) = await _make();
    await repo.save(const SavedPlace(PlaceSlot.home, 'A'));
    await repo.save(const SavedPlace(PlaceSlot.work, 'B'));
    await repo.clear(PlaceSlot.home);
    expect(repo.current, {PlaceSlot.work: const SavedPlace(PlaceSlot.work, 'B')});
  });

  test('blank address is rejected', () async {
    final (store, repo, _) = await _make();
    final result = await repo.save(const SavedPlace(PlaceSlot.home, '   '));
    expect(result, isA<Failed<void>>());
    expect((result as Failed<void>).failure, isA<ValidationFailure>());
    expect(store.contains(StorageKeys.places), isFalse);
  });

  test('corrupt stored places load as empty and log', () async {
    final (_, repo, logger) = await _make({StorageKeys.places: 'not json'});
    expect(repo.current, isEmpty);
    verify(() => logger.warning(any(), any(), any())).called(1);
  });

  test('reload emits what storage holds after a reset removed the places', () async {
    final (store, repo, _) = await _make();
    await repo.save(const SavedPlace(PlaceSlot.home, 'A'));
    final seen = <Map<PlaceSlot, SavedPlace>>[];
    final sub = repo.watch().listen(seen.add);
    await Future<void>.delayed(Duration.zero);
    expect(seen.last, isNotEmpty);

    // What the settings reset does to storage.
    expect(StorageKeys.preferenceKeys, contains(StorageKeys.places));
    for (final key in StorageKeys.preferenceKeys) {
      await store.remove(key);
    }
    repo.reload();
    await Future<void>.delayed(Duration.zero);

    expect(seen.last, isEmpty);
    await sub.cancel();
  });

  testWidgets('reset all settings: Home shows the place as not set and a tap sends nothing', (
    tester,
  ) async {
    addTearDown(getIt.reset);
    setMediaScreen(tester, const Size(1280, 720));
    final places = FakePlacesRepository();
    final app = TestApp(places: places);
    // Like the real reset: storage loses `places.v1` and nobody is told.
    when(app.repository.reset).thenAnswer((_) async {
      places.wipeStorage();
      return const Success(null);
    });
    final router = await app.pump(tester);
    final bar = find.byType(DestinationBar);

    // Save Home in Settings › Places.
    await app.placesCubit.save(PlaceSlot.home, 'Galle Face Green, Colombo');
    await tester.pumpAndSettle();
    expect(find.descendant(of: bar, matching: find.text('Not set')), findsOneWidget);

    // Settings › About › Reset.
    router.go(SettingsGroup.about.path);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Reset…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset…'));
    await tester.pumpAndSettle();
    expect(find.textContaining('your saved places are deleted'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();
    expect(app.placesCubit.state, isEmpty);

    router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.descendant(of: bar, matching: find.text('Not set')), findsNWidgets(2));
    await tester.tap(find.descendant(of: bar, matching: find.text('Home')));
    await tester.pumpAndSettle();
    expect((getIt<MapsLauncher>() as FakeMapsLauncher).calls, isEmpty);
    // A place not set opens Settings › Places instead.
    expect(router.state.uri.path, SettingsGroup.places.path);
  });
}
