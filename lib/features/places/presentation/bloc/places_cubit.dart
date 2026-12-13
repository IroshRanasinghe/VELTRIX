import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/utils/result.dart';
import '../../domain/entities/saved_place.dart';
import '../../domain/repositories/places_repository.dart';

/// The saved Home and Work places, app-wide (provided by `VeltrixApp`).
@injectable
class PlacesCubit extends Cubit<Map<PlaceSlot, SavedPlace>> {
  PlacesCubit(this._repository) : super(const {});

  final PlacesRepository _repository;
  StreamSubscription<Map<PlaceSlot, SavedPlace>>? _subscription;

  Future<void> start() async {
    await _subscription?.cancel();
    _subscription = _repository.watch().listen((places) {
      if (!isClosed) emit(places);
    });
  }

  Future<Result<void>> save(PlaceSlot slot, String address) =>
      _repository.save(SavedPlace(slot, address));

  Future<Result<void>> clear(PlaceSlot slot) => _repository.clear(slot);

  /// Picks up a change made behind the repository's back (a reset).
  void reload() => _repository.reload();

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
