import 'package:dio/dio.dart';
import 'package:grey_board/core/utils/logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> capturedLogs;

  setUp(() {
    capturedLogs = [];
    AppLogger.outputSink = capturedLogs.add;
  });

  tearDown(() {
    AppLogger.outputSink = null;
    AppLogger.debugModeOverride = null;
  });

  group('AppLogger debug gating', () {
    test('suppresses log, warning, and error when not in debug mode', () {
      AppLogger.debugModeOverride = false;

      AppLogger.log('debug diagnostic');
      AppLogger.warning('warning diagnostic');
      AppLogger.error(
        'error diagnostic',
        StateError('secret'),
        StackTrace.current,
      );

      expect(capturedLogs, isEmpty);
    });

    test(
      'resets override between tests and emits tagged lines in debug mode',
      () {
        expect(AppLogger.debugModeOverride, isNull);
        AppLogger.log('safe log');
        AppLogger.warning('safe warning');
        AppLogger.error('safe error');

        expect(capturedLogs, hasLength(3));
        expect(capturedLogs[0], contains('[APP_LOG]: safe log'));
        expect(capturedLogs[1], contains('[APP_WARNING]: safe warning'));
        expect(capturedLogs[2], contains('[APP_ERROR]: safe error'));
      },
    );
  });

  group('AppLogger.describeError redaction', () {
    test('redacts DioException payloads, headers, and response bodies', () {
      final request = RequestOptions(
        path: '/api/v1/orders',
        headers: {'Authorization': 'Bearer super-secret-jwt-token'},
        data: {'supplierName': 'Secret Supplier', 'totalAmount': 98765.43},
      );
      final dioError = DioException(
        requestOptions: request,
        type: DioExceptionType.badResponse,
        message: 'Detailed server failure with token super-secret-jwt-token',
        response: Response(
          requestOptions: request,
          statusCode: 400,
          data: {
            'error': 'Validation failed',
            'customerPhone': '+201001234567',
            'salary': 15000,
          },
        ),
      );

      final summary = AppLogger.describeError(dioError);

      expect(summary, 'DioException(status=400, type=badResponse)');
      expect(summary, isNot(contains('super-secret-jwt-token')));
      expect(summary, isNot(contains('Secret Supplier')));
      expect(summary, isNot(contains('98765.43')));
      expect(summary, isNot(contains('+201001234567')));
      expect(summary, isNot(contains('15000')));
    });

    test('handles DioException without response statusCode', () {
      final request = RequestOptions(path: '/api/v1/customers');
      final dioError = DioException(
        requestOptions: request,
        type: DioExceptionType.connectionTimeout,
      );

      expect(
        AppLogger.describeError(dioError),
        'DioException(type=connectionTimeout)',
      );
    });

    test(
      'redacts FormatException source JSON and generic exception messages',
      () {
        const formatError = FormatException(
          'Unexpected character',
          '{"balance":54321,"phone":"+201234567890"}',
        );
        final genericError = StateError('Private user@example.com failed');

        expect(AppLogger.describeError(formatError), 'FormatException');
        expect(AppLogger.describeError(genericError), 'StateError');
      },
    );
  });
}
