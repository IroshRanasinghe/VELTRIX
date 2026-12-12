import '../../../../core/utils/result.dart';
import '../entities/weather_report.dart';

abstract interface class WeatherRepository {
  /// Current conditions at the given coordinates.
  Future<Result<WeatherReport>> current({required double latitude, required double longitude});
}
