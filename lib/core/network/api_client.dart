import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../app/config/app_config.dart';
import '../errors/failures.dart';
import '../utils/result.dart';
import 'network_error_mapper.dart';

/// Converts raw response JSON into a typed value. Throw on unexpected shape.
typedef JsonDecoder<T> = T Function(Object? json);

/// Thin, consistent wrapper around [Dio] used by every remote data source.
///
/// Every call returns a [Result]: no Dio type or exception escapes. When no
/// API base URL is configured, calls fail fast with [ConfigurationFailure]
/// so the app keeps working without a backend.
@lazySingleton
class ApiClient {
  const ApiClient(this._dio, this._config);

  final Dio _dio;
  final AppConfig _config;

  Future<Result<T>> get<T>(
    String path, {
    required JsonDecoder<T> decode,
    Map<String, Object?>? query,
    Options? options,
    CancelToken? cancelToken,
  }) => _send(
    () =>
        _dio.get<Object?>(path, queryParameters: query, options: options, cancelToken: cancelToken),
    decode,
  );

  Future<Result<T>> post<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Map<String, Object?>? query,
    Options? options,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.post<Object?>(
      path,
      data: body,
      queryParameters: query,
      options: options,
      cancelToken: cancelToken,
    ),
    decode,
  );

  Future<Result<T>> put<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Options? options,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.put<Object?>(path, data: body, options: options, cancelToken: cancelToken),
    decode,
  );

  Future<Result<T>> patch<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Options? options,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.patch<Object?>(path, data: body, options: options, cancelToken: cancelToken),
    decode,
  );

  Future<Result<T>> delete<T>(
    String path, {
    required JsonDecoder<T> decode,
    Object? body,
    Options? options,
    CancelToken? cancelToken,
  }) => _send(
    () => _dio.delete<Object?>(path, data: body, options: options, cancelToken: cancelToken),
    decode,
  );

  Future<Result<T>> _send<T>(
    Future<Response<Object?>> Function() request,
    JsonDecoder<T> decode,
  ) async {
    if (!_config.hasApiBaseUrl) {
      return const Failed(ConfigurationFailure('API_BASE_URL is not configured'));
    }
    final Response<Object?> response;
    try {
      response = await request();
    } on DioException catch (e) {
      return Failed(mapDioException(e));
    }
    try {
      return Success(decode(response.data));
    } on Object catch (e) {
      return Failed(UnexpectedFailure('Unexpected response format: $e'));
    }
  }
}
