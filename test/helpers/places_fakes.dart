import 'dart:async';

import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/places/domain/entities/saved_place.dart';
import 'package:veltrix/features/places/domain/repositories/places_repository.dart';

class FakePlacesRepository implements PlacesRepository {
  FakePlacesRepository([Map<PlaceSlot, SavedPlace> initial = const {}]) : _places = {...initial};

  Map<PlaceSlot, SavedPlace> _places;
  final _changes = StreamController<Map<PlaceSlot, SavedPlace>>.broadcast();
  bool failWrites = false;

  @override
  Stream<Map<PlaceSlot, SavedPlace>> watch() async* {
    yield _places;
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> save(SavedPlace place) async {
    if (place.address.trim().isEmpty) return const Failed(ValidationFailure('Enter an address'));
    if (failWrites) return const Failed(StorageFailure());
    _places = {..._places, place.slot: SavedPlace(place.slot, place.address.trim())};
    _changes.add(_places);
    return const Success(null);
  }

  /// What a reset does to storage: the places are gone, nobody is told.
  void wipeStorage() => _places = const {};

  @override
  void reload() => _changes.add(_places);

  @override
  Future<Result<void>> clear(PlaceSlot slot) async {
    if (failWrites) return const Failed(StorageFailure());
    _places = {..._places}..remove(slot);
    _changes.add(_places);
    return const Success(null);
  }
}
