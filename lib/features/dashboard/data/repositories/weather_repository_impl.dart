import 'package:injectable/injectable.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/weather_report.dart';
import '../../domain/repositories/weather_repository.dart';
import '../datasources/weather_remote_data_source.dart';

@LazySingleton(as: WeatherRepository)
class WeatherRepositoryImpl implements WeatherRepository {
  const WeatherRepositoryImpl(this._remote);

  final WeatherRemoteDataSource _remote;

  @override
  Future<Result<WeatherReport>> current({
    required double latitude,
    required double longitude,
  }) async {
    try {
      return Success(await _remote.fetchCurrent(latitude: latitude, longitude: longitude));
    } on AppException catch (e) {
      return Failed(e.failure);
    } on Object catch (e) {
      return Failed(UnexpectedFailure('Weather unavailable: $e'));
    }
  }
}
