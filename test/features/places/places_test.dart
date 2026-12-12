import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/core/constants/storage_keys.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/storage/shared_preferences_key_value_store.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/places/data/local_places_repository.dart';
import 'package:veltrix/features/places/domain/entities/saved_place.dart';

import '../../helpers/mocks.dart';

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

  test('reset all settings clears places', () async {
    final (store, repo, _) = await _make();
    await repo.save(const SavedPlace(PlaceSlot.home, 'A'));
    expect(StorageKeys.preferenceKeys, contains(StorageKeys.places));
    for (final key in StorageKeys.preferenceKeys) {
      await store.remove(key);
    }
    expect(repo.current, isEmpty);
  });
}
