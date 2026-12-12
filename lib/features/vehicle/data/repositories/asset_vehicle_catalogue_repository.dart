import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/vehicle_catalogue.dart';
import '../../domain/repositories/vehicle_repositories.dart';
import '../datasources/vehicle_catalogue_parser.dart';

/// The catalogue bundled with the app as JSON. Extend it by editing
/// [assetPath]; no code change is needed unless a new body style is added.
@LazySingleton(as: VehicleCatalogueRepository)
class AssetVehicleCatalogueRepository implements VehicleCatalogueRepository {
  AssetVehicleCatalogueRepository(this._bundle, this._logger);

  static const assetPath = 'assets/vehicles/catalogue.json';

  final AssetBundle _bundle;
  final AppLogger _logger;
  Future<Result<VehicleCatalogue>>? _cached;

  @override
  Future<Result<VehicleCatalogue>> load() => _cached ??= _load().then((result) {
    // Retry next time instead of caching a failure.
    if (!result.isSuccess) _cached = null;
    return result;
  });

  Future<Result<VehicleCatalogue>> _load() async {
    try {
      final text = await _bundle.loadString(assetPath, cache: false);
      final json = jsonDecode(text);
      if (json is! Map<String, Object?>) throw const FormatException('Not a JSON object');
      final parser = VehicleCatalogueParser(
        onSkipped: (reason) => _logger.warning('Vehicle catalogue: skipped $reason'),
      );
      return Success(parser.parse(json));
    } on Object catch (e, s) {
      _logger.error('Could not load the vehicle catalogue', e, s);
      return const Failed(UnexpectedFailure('The vehicle catalogue could not be loaded'));
    }
  }
}
