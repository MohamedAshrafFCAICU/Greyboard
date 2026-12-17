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
    test(
      'attaches X-Correlation-ID, X-Device-Id, and X-Greyboard-* headers',
      () {
        final interceptor = CorrelationIdInterceptor(
          deviceIdProvider: () => 'device-uuid-1234',
          devicePlatformProvider: () => 'FlutterAndroid',
          deviceNameProvider: () => 'Google Pixel 9',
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
        expect(
          handler.forwarded!.headers[ApiConstants.greyboardDeviceIdHeader],
          equals('device-uuid-1234'),
        );
        expect(
          handler.forwarded!.headers[ApiConstants.greyboardClientHeader],
          equals('FlutterAndroid'),
        );
        expect(
          handler.forwarded!.headers[ApiConstants.greyboardDeviceNameHeader],
          equals('Google Pixel 9'),
        );
      },
    );

    test(
      'omits device ID and name headers when providers return null or empty',
      () {
        final interceptor = CorrelationIdInterceptor(
          deviceIdProvider: () => '',
          devicePlatformProvider: () => 'FlutteriOS',
          deviceNameProvider: () => '   ',
        );
        final options = RequestOptions(path: '/profile');
        final handler = _TestHandler();

        interceptor.onRequest(options, handler);

        expect(
          handler.forwarded!.headers.containsKey(ApiConstants.deviceIdHeader),
          isFalse,
        );
        expect(
          handler.forwarded!.headers.containsKey(
            ApiConstants.greyboardDeviceIdHeader,
          ),
          isFalse,
        );
        expect(
          handler.forwarded!.headers[ApiConstants.greyboardClientHeader],
          equals('FlutteriOS'),
        );
        expect(
          handler.forwarded!.headers.containsKey(
            ApiConstants.greyboardDeviceNameHeader,
          ),
          isFalse,
        );
      },
    );
  });
}
