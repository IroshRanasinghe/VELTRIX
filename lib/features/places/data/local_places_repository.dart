import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../core/constants/storage_keys.dart';
import '../../../core/errors/failures.dart';
import '../../../core/storage/key_value_store.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/result.dart';
import '../domain/entities/saved_place.dart';
import '../domain/repositories/places_repository.dart';

/// Places as one JSON map under `places.v1` (`{"home": "...", "work": "..."}`).
/// Unreadable data loads as empty.
@LazySingleton(as: PlacesRepository)
class LocalPlacesRepository implements PlacesRepository {
  LocalPlacesRepository(this._store, this._logger);

  final KeyValueStore _store;
  final AppLogger _logger;
  final StreamController<Map<PlaceSlot, SavedPlace>> _changes = StreamController.broadcast();

  Map<PlaceSlot, SavedPlace> get current {
    try {
      final json = _store.readJson(StorageKeys.places);
      if (json == null) return const {};
      return {
        for (final slot in PlaceSlot.values)
          if (json[slot.name] case final String address when address.trim().isNotEmpty)
            slot: SavedPlace(slot, address.trim()),
      };
    } on Object catch (e, s) {
      _logger.warning('Discarding unreadable places', e, s);
      return const {};
    }
  }

  @override
  Stream<Map<PlaceSlot, SavedPlace>> watch() async* {
    yield current;
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> save(SavedPlace place) async {
    final address = place.address.trim();
    if (address.isEmpty) return const Failed(ValidationFailure('Enter an address'));
    return _write({...current, place.slot: SavedPlace(place.slot, address)}, 'save');
  }

  @override
  Future<Result<void>> clear(PlaceSlot slot) => _write({...current}..remove(slot), 'clear');

  @override
  void reload() => _changes.add(current);

  Future<Result<void>> _write(Map<PlaceSlot, SavedPlace> places, String action) async {
    try {
      if (places.isEmpty) {
        await _store.remove(StorageKeys.places);
      } else {
        await _store.writeJson(StorageKeys.places, {
          for (final p in places.values) p.slot.name: p.address,
        });
      }
      _changes.add(places);
      return const Success(null);
    } on Object catch (e, s) {
      _logger.warning('Could not $action places', e, s);
      return const Failed(StorageFailure('Could not save your places'));
    }
  }
}
