import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/network/correlation_id_interceptor.dart';

class _TestHandler extends RequestInterceptorHandler {
  RequestOptions? forwarded;

  @override
  void next(RequestOptions requestOptions) {
    forwarded = requestOptions;
  }
}

void main() {
  group('CorrelationIdInterceptor', () {
    test('attaches X-Correlation-ID and persistent X-Device-Id', () {
      final interceptor = CorrelationIdInterceptor(
        deviceIdProvider: () => 'device-uuid-1234',
      );
      final options = RequestOptions(path: '/items');
      final handler = _TestHandler();

      interceptor.onRequest(options, handler);

      expect(handler.forwarded, isNotNull);
      expect(
        handler.forwarded!.headers[ApiConstants.correlationIdHeader],
        isNotEmpty,
      );
      expect(
        handler.forwarded!.headers[ApiConstants.deviceIdHeader],
        equals('device-uuid-1234'),
      );
    });

    test('omits X-Device-Id when deviceIdProvider returns null or empty', () {
      final interceptor = CorrelationIdInterceptor(deviceIdProvider: () => '');
      final options = RequestOptions(path: '/profile');
      final handler = _TestHandler();

      interceptor.onRequest(options, handler);

      expect(
        handler.forwarded!.headers.containsKey(ApiConstants.deviceIdHeader),
        isFalse,
      );
    });
  });
}
