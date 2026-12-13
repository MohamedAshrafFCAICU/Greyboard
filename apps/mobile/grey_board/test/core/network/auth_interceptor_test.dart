import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/network/auth_event_bus.dart';
import 'package:grey_board/core/network/auth_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryTokenStorage extends Fake implements ITokenStorage {
  String? accessToken;
  String? refreshToken;
  int clearCalls = 0;

  _InMemoryTokenStorage({this.accessToken, this.refreshToken});

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    this.accessToken = accessToken;
    if (refreshToken != null) {
      this.refreshToken = refreshToken;
    }
  }

  @override
  Future<void> clearTokens() async {
    clearCalls++;
    accessToken = null;
    refreshToken = null;
  }
}

class _CallbackAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _CallbackAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(
  Object body,
  int statusCode, {
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...?headers,
    },
  );
}

void main() {
  group('AuthInterceptor', () {
    test('deduplicates concurrent 401s into a single-flight refresh and retries all requests', () async {
      final tokens = _InMemoryTokenStorage(
        accessToken: 'expired-token',
        refreshToken: 'refresh-1',
      );
      final bus = AuthEventBus();
      addTearDown(bus.dispose);

      var refreshCalls = 0;
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = _CallbackAdapter((options) async {
          refreshCalls++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return _jsonResponse({
            'accessToken': 'fresh-token',
            'refreshToken': 'refresh-2',
          }, 200);
        });

      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        if (options.headers['Authorization'] == 'Bearer fresh-token') {
          return _jsonResponse({'ok': true, 'path': options.path}, 200);
        }
        return _jsonResponse({'error': 'Unauthorized'}, 401);
      });

      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokens,
          dio: dio,
          refreshDio: refreshDio,
          authEventBus: bus,
        ),
      );

      final results = await Future.wait([
        dio.get<Map<String, dynamic>>('/items/1'),
        dio.get<Map<String, dynamic>>('/items/2'),
        dio.get<Map<String, dynamic>>('/items/3'),
      ]);

      expect(refreshCalls, equals(1));
      expect(tokens.accessToken, equals('fresh-token'));
      expect(tokens.refreshToken, equals('refresh-2'));
      for (final res in results) {
        expect(res.statusCode, equals(200));
        expect(res.data?['ok'], isTrue);
      }
    });

    test('sessionEpoch guard suppresses stale unauthorized event after session advances', () async {
      final tokens = _InMemoryTokenStorage(
        accessToken: 'old-token',
        refreshToken: 'revoked-refresh',
      );
      final bus = AuthEventBus();
      addTearDown(bus.dispose);

      final unauthorizedEvents = <UnauthorizedReason>[];
      final sub = bus.onUnauthorized.listen(unauthorizedEvents.add);
      addTearDown(sub.cancel);

      final refreshCompleter = Completer<ResponseBody>();
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = _CallbackAdapter((_) => refreshCompleter.future);

      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio.httpClientAdapter = _CallbackAdapter((_) async {
        return _jsonResponse({'error': 'Unauthorized'}, 401);
      });
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokens,
          dio: dio,
          refreshDio: refreshDio,
          authEventBus: bus,
        ),
      );

      final requestFuture = dio.get<dynamic>('/protected');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // User logs in as a new account mid-flight, advancing sessionEpoch
      bus.advanceSessionEpoch();
      refreshCompleter.complete(
        _jsonResponse({'errorCode': 'TOKEN_REVOKED'}, 401),
      );

      await expectLater(requestFuture, throwsA(isA<DioException>()));
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(unauthorizedEvents, isEmpty);
      expect(tokens.clearCalls, equals(0));
    });

    test('429 Retry-After activates refresh cooldown and avoids hammering refresh endpoint', () async {
      var now = DateTime.utc(2026, 6, 1, 12, 0, 0);
      final tokens = _InMemoryTokenStorage(
        accessToken: 'expired-token',
        refreshToken: 'refresh-1',
      );
      final bus = AuthEventBus();
      addTearDown(bus.dispose);

      var refreshCalls = 0;
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = _CallbackAdapter((_) async {
          refreshCalls++;
          return _jsonResponse(
            {'error': 'Too many requests'},
            429,
            headers: {
              'retry-after': ['30'],
            },
          );
        });

      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio.httpClientAdapter = _CallbackAdapter((_) async {
        return _jsonResponse({'error': 'Unauthorized'}, 401);
      });
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokens,
          dio: dio,
          refreshDio: refreshDio,
          authEventBus: bus,
          nowProvider: () => now,
        ),
      );

      // First 401 triggers refresh -> 429 with Retry-After: 30s
      await expectLater(
        dio.get<dynamic>('/first'),
        throwsA(isA<DioException>()),
      );
      expect(refreshCalls, equals(1));
      expect(tokens.clearCalls, equals(0));

      // Second 401 within 30s cooldown skips refresh endpoint entirely
      now = now.add(const Duration(seconds: 10));
      await expectLater(
        dio.get<dynamic>('/second'),
        throwsA(isA<DioException>()),
      );
      expect(refreshCalls, equals(1));

      // After 30s cooldown expires, refresh is attempted again
      now = now.add(const Duration(seconds: 25));
      await expectLater(
        dio.get<dynamic>('/third'),
        throwsA(isA<DioException>()),
      );
      expect(refreshCalls, equals(2));
    });

    test(
      'clones FormData cleanly when retrying a 401 multipart upload',
      () async {
        final tokens = _InMemoryTokenStorage(
          accessToken: 'expired-token',
          refreshToken: 'refresh-1',
        );
        final bus = AuthEventBus();
        addTearDown(bus.dispose);

        final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
          ..httpClientAdapter = _CallbackAdapter((_) async {
            return _jsonResponse({
              'accessToken': 'fresh-token',
              'refreshToken': 'refresh-2',
            }, 200);
          });

        final seenFormDataInstances = <FormData>[];
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
        dio.httpClientAdapter = _CallbackAdapter((options) async {
          if (options.data is FormData) {
            seenFormDataInstances.add(options.data as FormData);
          }
          if (options.headers['Authorization'] == 'Bearer fresh-token') {
            return _jsonResponse({'uploaded': true}, 200);
          }
          return _jsonResponse({'error': 'Unauthorized'}, 401);
        });

        dio.interceptors.add(
          AuthInterceptor(
            tokenStorage: tokens,
            dio: dio,
            refreshDio: refreshDio,
            authEventBus: bus,
          ),
        );

        final formData = FormData.fromMap({
          'caption': 'hello',
          'file': MultipartFile.fromBytes([1, 2, 3, 4], filename: 'sample.bin'),
        });

        final response = await dio.post<Map<String, dynamic>>(
          '/uploads',
          data: formData,
        );

        expect(response.statusCode, equals(200));
        expect(response.data?['uploaded'], isTrue);
        expect(seenFormDataInstances, hasLength(2));
        expect(
          identical(seenFormDataInstances[0], seenFormDataInstances[1]),
          isFalse,
        );
      },
    );

    test('parseRetryAfterCooldown clamps to 5..60 seconds', () {
      Response<dynamic> responseWithRetryAfter(String value) {
        return Response<dynamic>(
          requestOptions: RequestOptions(path: '/auth/refresh'),
          statusCode: 429,
          headers: Headers.fromMap({
            'retry-after': [value],
          }),
        );
      }

      expect(
        AuthInterceptor.parseRetryAfterCooldown(null),
        equals(const Duration(seconds: 15)),
      );
      expect(
        AuthInterceptor.parseRetryAfterCooldown(responseWithRetryAfter('2')),
        equals(const Duration(seconds: 5)),
      );
      expect(
        AuthInterceptor.parseRetryAfterCooldown(responseWithRetryAfter('45')),
        equals(const Duration(seconds: 45)),
      );
      expect(
        AuthInterceptor.parseRetryAfterCooldown(responseWithRetryAfter('999')),
        equals(const Duration(seconds: 60)),
      );
    });

    test(
      'skipAuthRefresh extra bypasses 401 refresh interception on logout',
      () async {
        final tokens = _InMemoryTokenStorage(
          accessToken: 'expired-token',
          refreshToken: 'refresh-1',
        );
        final bus = AuthEventBus();
        addTearDown(bus.dispose);

        var refreshCalls = 0;
        final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
          ..httpClientAdapter = _CallbackAdapter((_) async {
            refreshCalls++;
            return _jsonResponse({}, 200);
          });

        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
        dio.httpClientAdapter = _CallbackAdapter((_) async {
          return _jsonResponse({'message': 'Session invalid'}, 401);
        });
        dio.interceptors.add(
          AuthInterceptor(
            tokenStorage: tokens,
            dio: dio,
            refreshDio: refreshDio,
            authEventBus: bus,
          ),
        );

        await expectLater(
          dio.post<void>(
            '/api/auth/logout',
            data: {'refreshToken': 'refresh-1'},
            options: Options(
              extra: const {AuthInterceptor.skipAuthRefreshExtraKey: true},
            ),
          ),
          throwsA(isA<DioException>()),
        );
        expect(refreshCalls, equals(0));
      },
    );

    test('triggers hard logout on Production .NET 401 JSON envelope without details/code', () async {
      final tokens = _InMemoryTokenStorage(
        accessToken: 'old-token',
        refreshToken: 'revoked-refresh',
      );
      final bus = AuthEventBus();
      addTearDown(bus.dispose);

      final reasons = <UnauthorizedReason>[];
      final sub = bus.onUnauthorized.listen(reasons.add);
      addTearDown(sub.cancel);

      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = _CallbackAdapter((_) async {
          return _jsonResponse({
            'statusCode': 401,
            'success': false,
            'message': 'Authentication token is invalid.',
            'traceId': '00-abc-123-00',
          }, 401);
        });

      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio.httpClientAdapter = _CallbackAdapter((_) async {
        return _jsonResponse({'message': 'Unauthorized'}, 401);
      });
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokens,
          dio: dio,
          refreshDio: refreshDio,
          authEventBus: bus,
        ),
      );

      await expectLater(
        dio.get<dynamic>('/api/course/enrolled'),
        throwsA(isA<DioException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(tokens.clearCalls, equals(1));
      expect(reasons, equals([UnauthorizedReason.sessionExpired]));
    });

    test('triggers hard logout on Development .NET details: SESSION_EXPIRED and preserves tokens on HTML 401', () async {
      final tokens = _InMemoryTokenStorage(
        accessToken: 'old-token',
        refreshToken: 'refresh-1',
      );
      final bus = AuthEventBus();
      addTearDown(bus.dispose);

      // 1. HTML WAF 401 stays transientFailure (tokens preserved)
      final htmlRefreshDio =
          Dio(BaseOptions(baseUrl: 'https://api.example.com'))
            ..httpClientAdapter = _CallbackAdapter((_) async {
              return ResponseBody.fromString(
                '<html><body>Gateway Auth Error</body></html>',
                401,
                headers: {
                  Headers.contentTypeHeader: ['text/html'],
                },
              );
            });

      final dio1 = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio1.httpClientAdapter = _CallbackAdapter((_) async {
        return _jsonResponse({'message': 'Unauthorized'}, 401);
      });
      dio1.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokens,
          dio: dio1,
          refreshDio: htmlRefreshDio,
          authEventBus: bus,
        ),
      );

      await expectLater(
        dio1.get<dynamic>('/api/course/enrolled'),
        throwsA(isA<DioException>()),
      );
      expect(tokens.clearCalls, equals(0));
      expect(tokens.refreshToken, equals('refresh-1'));

      // 2. Dev .NET details: SESSION_EXPIRED wipes tokens
      final devRefreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = _CallbackAdapter((_) async {
          return _jsonResponse({
            'statusCode': 401,
            'success': false,
            'message': 'Your session has expired. Please log in again.',
            'details': 'SESSION_EXPIRED',
          }, 401);
        });
      final dio2 = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio2.httpClientAdapter = _CallbackAdapter((_) async {
        return _jsonResponse({'message': 'Unauthorized'}, 401);
      });
      dio2.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokens,
          dio: dio2,
          refreshDio: devRefreshDio,
          authEventBus: bus,
        ),
      );

      await expectLater(
        dio2.get<dynamic>('/api/course/enrolled'),
        throwsA(isA<DioException>()),
      );
      expect(tokens.clearCalls, equals(1));
    });

    test('passes through /api/user/change-password business 401 without refresh or logout, while still refreshing expired JWT 401s', () async {
      final tokens = _InMemoryTokenStorage(
        accessToken: 'valid-token',
        refreshToken: 'refresh-1',
      );
      final bus = AuthEventBus();
      addTearDown(bus.dispose);

      var refreshCalls = 0;
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = _CallbackAdapter((_) async {
          refreshCalls++;
          return _jsonResponse({
            'statusCode': 401,
            'success': false,
            'details': 'TOKEN_REVOKED',
            'message': 'Session revoked',
          }, 401);
        });

      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        if (options.path.contains('/user/change-password')) {
          return _jsonResponse({
            'statusCode': 401,
            'success': false,
            'message': 'The current password is incorrect.',
          }, 401);
        }
        return _jsonResponse({
          'statusCode': 401,
          'success': false,
          'details': 'TOKEN_EXPIRED',
          'message': 'Token expired',
        }, 401);
      });
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokens,
          dio: dio,
          refreshDio: refreshDio,
          authEventBus: bus,
        ),
      );

      // Business 401 on /api/user/change-password never refreshes or wipes tokens.
      await expectLater(
        dio.post<dynamic>('/api/user/change-password', data: {}),
        throwsA(isA<DioException>()),
      );
      expect(refreshCalls, equals(0));
      expect(tokens.clearCalls, equals(0));

      // Actual expired JWT 401 on /api/user/change-password (without business message) still triggers refresh -> hard logout on revocation.
      final dioExpired = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dioExpired.httpClientAdapter = _CallbackAdapter((_) async {
        return _jsonResponse({
          'statusCode': 401,
          'success': false,
          'details': 'TOKEN_REVOKED',
          'message': 'Authentication failed.',
        }, 401);
      });
      dioExpired.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokens,
          dio: dioExpired,
          refreshDio: refreshDio,
          authEventBus: bus,
        ),
      );

      await expectLater(
        dioExpired.post<dynamic>('/api/user/change-password', data: {}),
        throwsA(isA<DioException>()),
      );
      expect(refreshCalls, equals(1));
      expect(tokens.clearCalls, equals(1));
    });
  });
}
