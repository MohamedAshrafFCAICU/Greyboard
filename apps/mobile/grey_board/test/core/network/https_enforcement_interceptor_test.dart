import 'package:dio/dio.dart';
import 'package:grey_board/core/network/https_enforcement_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAdapter implements HttpClientAdapter {
  bool called = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    called = true;
    return ResponseBody.fromString('{"ok":true}', 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('HttpsEnforcementInterceptor', () {
    test(
      'rejects insecure http:// requests when requireHttps is true',
      () async {
        final adapter = _StubAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'http://api.example.com'))
          ..httpClientAdapter = adapter
          ..interceptors.add(HttpsEnforcementInterceptor(requireHttps: true));

        await expectLater(
          () => dio.get('/notes'),
          throwsA(
            isA<DioException>().having(
              (e) => e.type,
              'type',
              DioExceptionType.badCertificate,
            ),
          ),
        );
        expect(adapter.called, isFalse);
      },
    );

    test('allows https:// requests when requireHttps is true', () async {
      final adapter = _StubAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter
        ..interceptors.add(HttpsEnforcementInterceptor(requireHttps: true));

      final response = await dio.get('/notes');
      expect(response.statusCode, 200);
      expect(adapter.called, isTrue);
    });

    test(
      'allows http:// requests when requireHttps is false (debug mode)',
      () async {
        final adapter = _StubAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'http://10.0.2.2:5112'))
          ..httpClientAdapter = adapter
          ..interceptors.add(HttpsEnforcementInterceptor(requireHttps: false));

        final response = await dio.get('/notes');
        expect(response.statusCode, 200);
        expect(adapter.called, isTrue);
      },
    );

    test('allows private LAN HTTP hosts when requireHttps is false and blocks them when true', () async {
      final debugAdapter = _StubAdapter();
      final debugDio = Dio(BaseOptions(baseUrl: 'http://192.168.1.50:5112'))
        ..httpClientAdapter = debugAdapter
        ..interceptors.add(HttpsEnforcementInterceptor(requireHttps: false));

      final debugResponse = await debugDio.get('/health');
      expect(debugResponse.statusCode, 200);
      expect(debugAdapter.called, isTrue);

      final releaseAdapter = _StubAdapter();
      final releaseDio = Dio(BaseOptions(baseUrl: 'http://192.168.1.50:5112'))
        ..httpClientAdapter = releaseAdapter
        ..interceptors.add(HttpsEnforcementInterceptor(requireHttps: true));

      await expectLater(
        () => releaseDio.get('/health'),
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.badCertificate,
          ),
        ),
      );
      expect(releaseAdapter.called, isFalse);
    });
  });
}
