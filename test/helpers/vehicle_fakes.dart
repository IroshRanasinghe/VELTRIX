import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/utils/result.dart';
import 'package:veltrix/features/vehicle/data/datasources/vehicle_catalogue_parser.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_catalogue.dart';
import 'package:veltrix/features/vehicle/domain/entities/vehicle_profile.dart';
import 'package:veltrix/features/vehicle/domain/repositories/vehicle_repositories.dart';

/// The real bundled catalogue, read from disk (tests run from the root).
VehicleCatalogue bundledCatalogue() => const VehicleCatalogueParser().parse(bundledCatalogueJson());

Map<String, Object?> bundledCatalogueJson() =>
    jsonDecode(File('assets/vehicles/catalogue.json').readAsStringSync()) as Map<String, Object?>;

class FakeVehicleCatalogueRepository implements VehicleCatalogueRepository {
  FakeVehicleCatalogueRepository([VehicleCatalogue? catalogue])
    : catalogue = catalogue ?? bundledCatalogue();

  VehicleCatalogue catalogue;
  bool fail = false;
  int loads = 0;

  @override
  Future<Result<VehicleCatalogue>> load() async {
    loads++;
    return fail ? const Failed(UnexpectedFailure('broken')) : Success(catalogue);
  }
}

class FakeVehicleProfileRepository implements VehicleProfileRepository {
  FakeVehicleProfileRepository([this._profile]);

  VehicleProfile? _profile;
  final _changes = StreamController<VehicleProfile?>.broadcast();
  bool failWrites = false;
  final List<VehicleProfile> saves = [];
  int clears = 0;

  @override
  VehicleProfile? get current => _profile;

  @override
  Stream<VehicleProfile?> watch() async* {
    yield _profile;
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> save(VehicleProfile profile) async {
    if (failWrites) return const Failed(StorageFailure());
    saves.add(profile);
    _profile = profile;
    _changes.add(profile);
    return const Success(null);
  }

  @override
  Future<Result<void>> clear() async {
    if (failWrites) return const Failed(StorageFailure());
    clears++;
    _profile = null;
    _changes.add(null);
    return const Success(null);
  }
}

class FakeVehiclePhotoRepository implements VehiclePhotoRepository {
  FakeVehiclePhotoRepository({this.isSupported = true});

  @override
  final bool isSupported;

  /// What the next [pick] returns: a path, `null` (cancelled) or a failure.
  Result<String?> nextPick = const Success('/app/vehicle_photos/one.jpg');
  final List<String> discarded = [];

  @override
  Future<Result<String?>> pick() async => nextPick;

  @override
  Future<bool> exists(String path) async => true;

  @override
  Future<void> discard(String path) async => discarded.add(path);
}
