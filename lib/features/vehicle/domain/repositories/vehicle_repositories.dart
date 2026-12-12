import '../../../../core/utils/result.dart';
import '../entities/vehicle_catalogue.dart';
import '../entities/vehicle_profile.dart';

/// Source of the vehicles the Garage offers.
abstract interface class VehicleCatalogueRepository {
  /// Loads the catalogue once and caches it.
  Future<Result<VehicleCatalogue>> load();
}

/// The user's saved vehicle, kept on this device.
abstract interface class VehicleProfileRepository {
  /// The saved vehicle, or `null` when none is saved or it is unreadable.
  VehicleProfile? get current;

  /// The saved vehicle now and after every save or reset.
  Stream<VehicleProfile?> watch();

  Future<Result<void>> save(VehicleProfile profile);

  /// Forgets the saved vehicle (back to the empty Garage).
  Future<Result<void>> clear();
}

/// User-provided vehicle pictures, copied into app storage so they survive
/// the original being moved or deleted.
abstract interface class VehiclePhotoRepository {
  /// This platform can pick images.
  bool get isSupported;

  /// Lets the user choose an image and returns the stored copy's path, or
  /// `null` when they cancelled.
  Future<Result<String?>> pick();

  /// Whether [path] still exists (it may have been cleared by the OS).
  Future<bool> exists(String path);

  /// Deletes a stored copy. Paths outside app storage are left alone.
  Future<void> discard(String path);
}
