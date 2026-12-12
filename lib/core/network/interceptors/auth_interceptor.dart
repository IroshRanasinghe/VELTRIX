import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../errors/exceptions.dart';
import '../auth_token_provider.dart';

/// Attaches `Authorization: Bearer <token>` when a token is available.
///
/// Opt a request out with `Options(extra: {AuthInterceptor.skipAuthKey: true})`.
@lazySingleton
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenProvider);

  static const skipAuthKey = 'skipAuth';

  final AuthTokenProvider _tokenProvider;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.extra[skipAuthKey] != true) {
      try {
        final token = await _tokenProvider.accessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      } on AppException {
        // Secure storage unavailable on this platform: send unauthenticated.
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      try {
        await _tokenProvider.onUnauthorized();
      } on AppException {
        // Nothing to clear; still surface the original 401.
      }
    }
    handler.next(err);
  }
}
