import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/storage/key_value_store.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/vehicle_catalogue.dart';
import '../../domain/entities/vehicle_profile.dart';
import '../../domain/repositories/vehicle_repositories.dart';

/// The saved vehicle as a small JSON object in local storage.
///
/// A singleton for the app's lifetime, so the Home hero and the Garage
/// share one [watch] stream.
@LazySingleton(as: VehicleProfileRepository)
class LocalVehicleProfileRepository implements VehicleProfileRepository {
  LocalVehicleProfileRepository(this._store, this._logger);

  final KeyValueStore _store;
  final AppLogger _logger;
  final StreamController<VehicleProfile?> _changes = StreamController.broadcast();

  @override
  VehicleProfile? get current {
    try {
      final json = _store.readJson(StorageKeys.vehicleProfile);
      return json == null ? null : profileFromJson(json);
    } on Object catch (e, s) {
      _logger.warning('Discarding unreadable vehicle profile', e, s);
      return null;
    }
  }

  @override
  Stream<VehicleProfile?> watch() async* {
    yield current;
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> save(VehicleProfile profile) async {
    try {
      await _store.writeJson(StorageKeys.vehicleProfile, profileToJson(profile));
      _changes.add(profile);
      return const Success(null);
    } on Object catch (e, s) {
      _logger.warning('Could not save the vehicle profile', e, s);
      return const Failed(StorageFailure('Could not save your vehicle'));
    }
  }

  @override
  Future<Result<void>> clear() async {
    try {
      await _store.remove(StorageKeys.vehicleProfile);
      _changes.add(null);
      return const Success(null);
    } on Object catch (e, s) {
      _logger.warning('Could not clear the vehicle profile', e, s);
      return const Failed(StorageFailure('Could not reset your vehicle'));
    }
  }

  /// Stored shape (`settings.vehicle.v1`). Unknown keys are ignored; a
  /// missing make, model or year means "no vehicle".
  static Map<String, Object?> profileToJson(VehicleProfile profile) => {
    'make': profile.makeId,
    'model': profile.modelId,
    'year': profile.year,
    'variant': ?profile.variantId,
    'paint': ?profile.paintId,
    'custom': ?profile.customArgb,
    'finish': profile.finish.name,
    'photo': ?profile.photoPath,
  };

  static VehicleProfile? profileFromJson(Map<String, Object?> json) {
    final make = json['make'];
    final model = json['model'];
    final year = json['year'];
    if (make is! String || model is! String || year is! int) return null;
    String? optional(String key) => switch (json[key]) {
      final String value when value.isNotEmpty => value,
      _ => null,
    };
    return VehicleProfile(
      makeId: make,
      modelId: model,
      year: year,
      variantId: optional('variant'),
      paintId: optional('paint'),
      customArgb: switch (json['custom']) {
        final int argb => argb | 0xFF000000,
        _ => null,
      },
      finish: PaintFinish.parse(optional('finish')),
      photoPath: optional('photo'),
    );
  }
}
