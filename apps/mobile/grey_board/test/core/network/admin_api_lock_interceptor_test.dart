import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/network/admin_api_lock_interceptor.dart';

class _StubTokenStorage extends Fake implements ITokenStorage {
  final String? role;
  final String? accessToken;

  _StubTokenStorage({this.role, this.accessToken});

  @override
  Future<String?> getUserRole() async => role;

  @override
  Future<String?> getAccessToken() async => accessToken;
}

class _PassThroughAdapter implements HttpClientAdapter {
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      '{"ok":true}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

String _jwtWithRole(Object roleClaim) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256"}'));
  final body = base64Url.encode(
    utf8.encode(jsonEncode({'uid': '1', 'role': roleClaim})),
  );
  return '$header.$body.sig';
}

void main() {
  group('AdminApiLockInterceptor', () {
    test(
      'blocks non-whitelisted endpoints with synthetic 403 when role is Admin',
      () async {
        final adapter = _PassThroughAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
          ..httpClientAdapter = adapter
          ..interceptors.add(
            AdminApiLockInterceptor(
              tokenStorage: _StubTokenStorage(role: 'Admin'),
            ),
          );

        await expectLater(
          dio.get<dynamic>('/api/course/enrolled'),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              '403',
              403,
            ),
          ),
        );
        await expectLater(
          dio.get<dynamic>('/api/admin/../course/enrolled'),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              '403',
              403,
            ),
          ),
        );
        await expectLater(
          dio.get<dynamic>('/api/user/other-endpoint'),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              '403',
              403,
            ),
          ),
        );
        await expectLater(
          dio.get<dynamic>('/api/admin-spoof/users'),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              '403',
              403,
            ),
          ),
        );
        expect(adapter.calls, equals(0));
      },
    );

    test('allows exact admin, auth, health, and whitelisted /api/user/* paths for Admin (including List JWT claim)', () async {
      final adapter = _PassThroughAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter
        ..interceptors.add(
          AdminApiLockInterceptor(
            tokenStorage: _StubTokenStorage(
              role: null,
              accessToken: _jwtWithRole(['User', 'admin']),
            ),
          ),
        );

      final allowedPaths = [
        '/health',
        '/api/admin',
        '/api/admin/users?page=1',
        '/api/auth/logout',
        '/api/auth/refresh-token',
        '/api/user/profile',
        '/api/user/profile/picture',
        '/api/user/change-password',
        '/api/user/change-email',
        '/api/user/complete-profile',
        '/api/user/confirm-email-change',
      ];

      for (final path in allowedPaths) {
        final res = await dio.get<dynamic>(path);
        expect(res.statusCode, equals(200));
      }
      expect(adapter.calls, equals(allowedPaths.length));
    });

    test(
      'does not block non-Admin users on student/course endpoints',
      () async {
        final adapter = _PassThroughAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
          ..httpClientAdapter = adapter
          ..interceptors.add(
            AdminApiLockInterceptor(
              tokenStorage: _StubTokenStorage(role: 'User'),
            ),
          );

        final res = await dio.get<dynamic>('/api/course/enrolled');
        expect(res.statusCode, equals(200));
        expect(adapter.calls, equals(1));
      },
    );
  });
}
