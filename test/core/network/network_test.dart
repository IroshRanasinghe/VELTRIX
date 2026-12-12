import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veltrix/app/config/app_config.dart';
import 'package:veltrix/core/errors/failures.dart';
import 'package:veltrix/core/network/api_client.dart';
import 'package:veltrix/core/network/dio_factory.dart';
import 'package:veltrix/core/network/interceptors/auth_interceptor.dart';
import 'package:veltrix/core/network/network_error_mapper.dart';
import 'package:veltrix/core/utils/result.dart';

import '../../helpers/mocks.dart';

/// Answers every request in-process so no real network is touched.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? _, Future<void>? _) async {
    lastRequest = options;
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(String body, int status) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  group('mapDioException', () {
    final request = RequestOptions(path: '/x');

    DioException error(DioExceptionType type, {int? status, Object? data}) => DioException(
      requestOptions: request,
      type: type,
      response: status == null
          ? null
          : Response<Object?>(requestOptions: request, statusCode: status, data: data),
    );

    test('timeouts', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(
          mapDioException(error(type)),
          isA<NetworkFailure>().having((f) => f.reason, 'reason', NetworkFailureReason.timeout),
        );
      }
    });

    test('no connection', () {
      expect(
        (mapDioException(error(DioExceptionType.connectionError)) as NetworkFailure).reason,
        NetworkFailureReason.noConnection,
      );
    });

    test('401 and 403 map to UnauthorizedFailure', () {
      expect(
        mapDioException(error(DioExceptionType.badResponse, status: 401)),
        isA<UnauthorizedFailure>(),
      );
      expect(
        mapDioException(error(DioExceptionType.badResponse, status: 403)),
        isA<UnauthorizedFailure>(),
      );
    });

    test('server errors keep status and server message', () {
      final failure = mapDioException(
        error(DioExceptionType.badResponse, status: 503, data: {'message': 'Maintenance'}),
      );
      expect(failure, const ServerFailure(statusCode: 503, message: 'Maintenance'));
    });
  });

  group('ApiClient', () {
    test('fails fast with ConfigurationFailure when no base URL is set', () async {
      const config = AppConfig(environment: AppEnvironment.development, apiBaseUrl: '');
      final client = ApiClient(Dio(), config);
      final result = await client.get('/status', decode: (json) => json);
      expect(result.failureOrNull, isA<ConfigurationFailure>());
    });

    test('decodes successful responses', () async {
      final dio = Dio(BaseOptions(baseUrl: testConfig.apiBaseUrl))
        ..httpClientAdapter = _FakeAdapter((_) => _json('{"name":"veltrix"}', 200));
      final client = ApiClient(dio, testConfig);

      final result = await client.get(
        '/info',
        decode: (json) => (json! as Map<String, Object?>)['name']! as String,
      );

      expect(result, const Success('veltrix'));
    });

    test('maps HTTP errors to failures', () async {
      final dio = Dio(BaseOptions(baseUrl: testConfig.apiBaseUrl))
        ..httpClientAdapter = _FakeAdapter((_) => _json('{"error":"boom"}', 500));
      final result = await ApiClient(dio, testConfig).post('/x', decode: (json) => json);
      expect(result.failureOrNull, const ServerFailure(statusCode: 500, message: 'boom'));
    });

    test('maps decoding errors to UnexpectedFailure', () async {
      final dio = Dio(BaseOptions(baseUrl: testConfig.apiBaseUrl))
        ..httpClientAdapter = _FakeAdapter((_) => _json('[]', 200));
      final result = await ApiClient(
        dio,
        testConfig,
      ).get('/x', decode: (json) => (json! as Map<String, Object?>)['a']);
      expect(result.failureOrNull, isA<UnexpectedFailure>());
    });
  });

  group('createDio + AuthInterceptor', () {
    late MockAuthTokenProvider tokens;

    setUp(() {
      tokens = MockAuthTokenProvider();
      when(tokens.onUnauthorized).thenAnswer((_) async {});
    });

    test('applies config: base URL and timeouts', () {
      when(tokens.accessToken).thenAnswer((_) async => null);
      final dio = createDio(config: testConfig, authInterceptor: AuthInterceptor(tokens));
      expect(dio.options.baseUrl, testConfig.apiBaseUrl);
      expect(dio.options.connectTimeout, testConfig.connectTimeout);
      expect(dio.options.receiveTimeout, testConfig.receiveTimeout);
    });

    test('adds bearer token when available', () async {
      when(tokens.accessToken).thenAnswer((_) async => 'secret');
      final adapter = _FakeAdapter((_) => _json('{}', 200));
      final dio = createDio(config: testConfig, authInterceptor: AuthInterceptor(tokens))
        ..httpClientAdapter = adapter;

      await dio.get<Object?>('/me');

      expect(adapter.lastRequest!.headers['Authorization'], 'Bearer secret');
    });

    test('skipAuth omits the header', () async {
      when(tokens.accessToken).thenAnswer((_) async => 'secret');
      final adapter = _FakeAdapter((_) => _json('{}', 200));
      final dio = createDio(config: testConfig, authInterceptor: AuthInterceptor(tokens))
        ..httpClientAdapter = adapter;

      await dio.get<Object?>(
        '/public',
        options: Options(extra: {AuthInterceptor.skipAuthKey: true}),
      );

      expect(adapter.lastRequest!.headers.containsKey('Authorization'), isFalse);
      verifyNever(tokens.accessToken);
    });

    test('401 notifies the token provider', () async {
      when(tokens.accessToken).thenAnswer((_) async => 'expired');
      final dio = createDio(config: testConfig, authInterceptor: AuthInterceptor(tokens))
        ..httpClientAdapter = _FakeAdapter((_) => _json('{}', 401));

      await expectLater(dio.get<Object?>('/me'), throwsA(isA<DioException>()));
      verify(tokens.onUnauthorized).called(1);
    });
  });
}
