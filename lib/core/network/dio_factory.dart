import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../../app/config/app_config.dart';
import 'interceptors/auth_interceptor.dart';

/// Builds the single, centrally configured [Dio] instance.
///
/// Interceptor order matters: headers/auth are added before the logger so
/// logs show the final request; the logger is last so it also sees errors
/// already processed by earlier interceptors.
Dio createDio({required AppConfig config, required AuthInterceptor authInterceptor}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.connectTimeout,
      sendTimeout: config.sendTimeout,
      receiveTimeout: config.receiveTimeout,
      responseType: ResponseType.json,
      headers: {
        Headers.acceptHeader: Headers.jsonContentType,
        'X-Client-Platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      },
    ),
  );

  dio.interceptors.add(authInterceptor);

  if (config.enableNetworkLogging) {
    dio.interceptors.add(
      PrettyDioLogger(requestHeader: true, requestBody: true, responseBody: true, compact: true),
    );
  }
  return dio;
}

/// Builds a [Dio] for a third-party public API at [baseUrl].
///
/// Shares timeouts and debug logging with the app's client but has no auth
/// interceptor and no custom headers, so credentials never reach third
/// parties and browsers send simple CORS requests on web.
Dio createPublicApiDio({required AppConfig config, required String baseUrl}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: config.connectTimeout,
      sendTimeout: config.sendTimeout,
      receiveTimeout: config.receiveTimeout,
      responseType: ResponseType.json,
    ),
  );
  if (config.enableNetworkLogging) {
    dio.interceptors.add(PrettyDioLogger(responseBody: false, compact: true));
  }
  return dio;
}
