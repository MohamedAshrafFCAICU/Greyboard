import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/network/admin_api_lock_interceptor.dart';
import 'package:grey_board/core/network/http_logging_interceptor.dart';
import 'package:grey_board/core/network/https_enforcement_interceptor.dart';

class _StubAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) responder;

  _StubAdapter(this.responder);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return responder(options);
  }

  @override
  void close({bool force = false}) {}
}

class _AdminTokenStorage extends Fake implements ITokenStorage {
  @override
  Future<String?> getUserRole() async => 'Admin';

  @override
  Future<String?> getAccessToken() async => null;
}

void main() {
  late List<String> capturedLogs;

  setUp(() {
    capturedLogs = [];
    HttpLoggingInterceptor.debugModeOverride = true;
    HttpLoggingInterceptor.outputSink = capturedLogs.add;
  });

  tearDown(() {
    HttpLoggingInterceptor.debugModeOverride = null;
    HttpLoggingInterceptor.outputSink = null;
  });

  group('HttpLoggingInterceptor', () {
    test('logs single-line 200 OK without leaking request/response bodies or headers', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.greyboard.test'))
        ..httpClientAdapter = _StubAdapter(
          (_) async => ResponseBody.fromString(
            jsonEncode({'token': 'secret-jwt-value'}),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          ),
        )
        ..interceptors.add(HttpLoggingInterceptor());

      await dio.post(
        '/api/auth/login',
        data: {'username': 'omar', 'password': 'SuperSecretPassword1!'},
        options: Options(headers: {'Authorization': 'Bearer top-secret'}),
      );

      expect(capturedLogs, hasLength(1));
      final line = capturedLogs.single;
      expect(
        line,
        matches(r'^✅ \[API\] POST /api/auth/login -> 200 OK \(\d+ms\)$'),
      );
      expect(line, isNot(contains('SuperSecretPassword1!')));
      expect(line, isNot(contains('secret-jwt-value')));
      expect(line, isNot(contains('top-secret')));
      expect(line, isNot(contains('Authorization')));
    });

    test('logs two-line 401 Unauthorized and sanitized reason without body leakage', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.greyboard.test'))
        ..httpClientAdapter = _StubAdapter(
          (_) async => ResponseBody.fromString(
            '{"message":"Invalid credentials"}',
            401,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          ),
        )
        ..interceptors.add(HttpLoggingInterceptor());

      await expectLater(
        () => dio.post('/api/auth/login', data: {'username': 'bad'}),
        throwsA(isA<DioException>()),
      );

      expect(capturedLogs, hasLength(2));
      expect(
        capturedLogs[0],
        matches(
          r'^❌ \[API\] POST /api/auth/login -> 401 Unauthorized \(\d+ms\)$',
        ),
      );
      expect(capturedLogs[1], startsWith('[API]   ↳ Reason:'));
    });

    test('logs single-line ↪️ marker on 3xx responses', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.greyboard.test'))
        ..httpClientAdapter = _StubAdapter(
          (_) async => ResponseBody.fromString('', 304),
        )
        ..interceptors.add(HttpLoggingInterceptor());

      final response = await dio.get<void>(
        '/api/courses',
        options: Options(validateStatus: (status) => status == 304),
      );
      expect(response.statusCode, equals(304));
      expect(capturedLogs, hasLength(1));
      expect(
        capturedLogs.single,
        matches(r'^↪️ \[API\] GET /api/courses -> 304 Not Modified \(\d+ms\)$'),
      );
    });

    test('logs validation field names only and redacts query codes, JWTs, hex tokens, and attempted values', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.greyboard.test'))
        ..httpClientAdapter = _StubAdapter(
          (_) async => ResponseBody.fromString(
            jsonEncode({
              'message': 'Email is not confirmed for eyJhbGciOiJIUzI1.payload123.sig456789 and 0123456789abcdef0123456789abcdef',
              'errors': [
                {
                  'field': 'Email',
                  'message': 'Invalid email',
                  'attemptedValue': 'SecretAttemptedValue99',
                },
              ],
            }),
            400,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          ),
        )
        ..interceptors.add(HttpLoggingInterceptor());

      await expectLater(
        () => dio.post(
          '/api/auth/confirm-email',
          queryParameters: {
            'page': '1',
            'code': 'abcdef0123456789abcdef0123456789',
          },
          data: {'password': 'TopSecretPassword1!'},
        ),
        throwsA(isA<DioException>()),
      );

      expect(capturedLogs, hasLength(2));
      expect(
        capturedLogs[0],
        contains('/api/auth/confirm-email?page=1&code=[REDACTED]'),
      );
      expect(capturedLogs[1], contains('Fields: [Email]'));
      expect(capturedLogs[1], contains('[REDACTED_JWT]'));
      expect(capturedLogs[1], contains('[REDACTED_TOKEN]'));
      expect(
        capturedLogs.join('\n'),
        isNot(contains('SecretAttemptedValue99')),
      );
      expect(capturedLogs.join('\n'), isNot(contains('TopSecretPassword1!')));
      expect(
        capturedLogs.join('\n'),
        isNot(contains('abcdef0123456789abcdef0123456789')),
      );
    });

    test('logs two-line ERROR connectionError on network failure', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.greyboard.test'))
        ..httpClientAdapter = _StubAdapter((options) async {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
            message: 'Connection refused',
          );
        })
        ..interceptors.add(HttpLoggingInterceptor());

      await expectLater(() => dio.get('/health'), throwsA(isA<DioException>()));

      expect(capturedLogs, hasLength(2));
      expect(
        capturedLogs[0],
        matches(r'^❌ \[API\] GET /health -> ERROR connectionError \(\d+ms\)$'),
      );
      expect(capturedLogs[1], startsWith('[API]   ↳ Reason: connectionError'));
    });

    test('logs synthetic Admin 403 and HTTPS rejection when chained after guard interceptors', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://api.greyboard.test'))
        ..httpClientAdapter = _StubAdapter(
          (_) async => ResponseBody.fromString('{}', 200),
        )
        ..interceptors.addAll([
          HttpsEnforcementInterceptor(requireHttps: true),
          AdminApiLockInterceptor(tokenStorage: _AdminTokenStorage()),
          HttpLoggingInterceptor(),
        ]);

      // 1. Blocked by HttpsEnforcementInterceptor before AdminApiLock/adapter.
      await expectLater(
        () => dio.get('/api/courses'),
        throwsA(isA<DioException>()),
      );
      expect(capturedLogs, hasLength(2));
      expect(
        capturedLogs[0],
        matches(
          r'^❌ \[API\] GET /api/courses -> ERROR badCertificate \(\d+ms\)$',
        ),
      );

      // 2. HTTPS passes HttpsEnforcementInterceptor, blocked by AdminApiLockInterceptor.
      capturedLogs.clear();
      await expectLater(
        () => dio.get('https://api.greyboard.test/api/courses'),
        throwsA(isA<DioException>()),
      );
      expect(capturedLogs, hasLength(2));
      expect(
        capturedLogs[0],
        matches(r'^❌ \[API\] GET /api/courses -> 403 Forbidden \(\d+ms\)$'),
      );
    });

    test('suppresses all output when debug mode is disabled', () async {
      HttpLoggingInterceptor.debugModeOverride = false;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.greyboard.test'))
        ..httpClientAdapter = _StubAdapter(
          (_) async => ResponseBody.fromString('{}', 200),
        )
        ..interceptors.add(HttpLoggingInterceptor());

      await dio.post('/api/auth/refresh-token');
      expect(capturedLogs, isEmpty);
    });
  });
}
