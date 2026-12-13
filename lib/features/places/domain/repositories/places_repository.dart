import '../../../../core/utils/result.dart';
import '../entities/saved_place.dart';

/// Home and Work addresses, kept on this device.
abstract interface class PlacesRepository {
  /// The saved places now and after every save or clear.
  Stream<Map<PlaceSlot, SavedPlace>> watch();

  /// Rejects a blank address with a `ValidationFailure`.
  Future<Result<void>> save(SavedPlace place);

  Future<Result<void>> clear(PlaceSlot slot);

  /// Re-reads storage and emits what it holds now, for when something else
  /// changed it (Settings › About › Reset removes `places.v1`).
  void reload();
}
