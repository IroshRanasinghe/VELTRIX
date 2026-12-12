import 'package:dio/dio.dart';

import '../errors/failures.dart';

/// Single place where transport errors become domain [Failure]s.
Failure mapDioException(DioException exception) {
  switch (exception.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const NetworkFailure(NetworkFailureReason.timeout, 'Request timed out');
    case DioExceptionType.connectionError:
      return const NetworkFailure(NetworkFailureReason.noConnection, 'No connection');
    case DioExceptionType.cancel:
      return const NetworkFailure(NetworkFailureReason.cancelled, 'Request cancelled');
    case DioExceptionType.badCertificate:
      return const NetworkFailure(
        NetworkFailureReason.badCertificate,
        'Untrusted server certificate',
      );
    case DioExceptionType.badResponse:
      return _mapResponse(exception.response);
    case DioExceptionType.unknown:
      return NetworkFailure(NetworkFailureReason.unknown, exception.message ?? 'Network error');
  }
}

Failure _mapResponse(Response<Object?>? response) {
  final status = response?.statusCode;
  final serverMessage = _extractMessage(response?.data);
  if (status == 401 || status == 403) {
    return UnauthorizedFailure(serverMessage ?? 'Authentication required');
  }
  return ServerFailure(statusCode: status, message: serverMessage ?? 'Server error ($status)');
}

/// Reads a human-readable message from common error envelopes:
/// `{"message": "..."}` or `{"error": "..."}`.
String? _extractMessage(Object? data) {
  if (data is Map<String, Object?>) {
    for (final key in const ['message', 'error']) {
      final value = data[key];
      if (value is String && value.isNotEmpty) return value;
    }
  }
  return null;
}
