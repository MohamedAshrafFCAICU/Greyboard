import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/utils/logger.dart';
import 'package:grey_board/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Release Hardening — ApiConstants & dotenv absence safety', () {
    test('ApiConstants falls back cleanly without throwing when dotenv is not loaded', () {
      dotenv.clean();
      expect(dotenv.isInitialized, isFalse);

      expect(
        ApiConstants.baseUrl,
        equals(
          kReleaseMode
              ? ApiConstants.defaultProductionBaseUrl
              : ApiConstants.localAndroidEmulatorBaseUrl,
        ),
      );
      expect(ApiConstants.localBaseUrl, isNull);
      expect(ApiConstants.apiKey, isNull);
    });
  });

  group(
    'Release Hardening — BootstrapErrorApp & sanitized global error handlers',
    () {
      testWidgets(
        'BootstrapErrorApp renders recovery UI without exposing secrets or raw stack traces',
        (tester) async {
          await tester.pumpWidget(const BootstrapErrorApp());

          expect(find.text('Unable to start Greyboard'), findsOneWidget);
          expect(
            find.textContaining('An unexpected error occurred during startup.'),
            findsOneWidget,
          );
          expect(find.textContaining('Exception'), findsNothing);
          expect(find.textContaining('StackTrace'), findsNothing);
        },
      );

      test('installGlobalErrorHandlers logs sanitized classification without leaking raw secret payloads', () {
        final previousFlutterError = FlutterError.onError;
        final previousPlatformError = PlatformDispatcher.instance.onError;
        final capturedLines = <String>[];

        AppLogger.debugModeOverride = true;
        AppLogger.outputSink = capturedLines.add;

        try {
          installGlobalErrorHandlers();

          final sensitiveException = DioException(
            requestOptions: RequestOptions(path: '/api/auth/login'),
            response: Response(
              requestOptions: RequestOptions(path: '/api/auth/login'),
              statusCode: 500,
              data: {'secret_token': 'SENSITIVE_SECRET_VALUE_DO_NOT_LEAK'},
            ),
            type: DioExceptionType.badResponse,
            message: 'Bearer SENSITIVE_SECRET_VALUE_DO_NOT_LEAK',
          );

          FlutterError.onError?.call(
            FlutterErrorDetails(exception: sensitiveException),
          );
          PlatformDispatcher.instance.onError?.call(
            sensitiveException,
            StackTrace.empty,
          );

          final output = capturedLines.join('\n');
          expect(output, contains('[FlutterError] DioException('));
          expect(output, contains('status=500'));
          expect(output, contains('[PlatformError] DioException('));
          expect(output, isNot(contains('SENSITIVE_SECRET_VALUE_DO_NOT_LEAK')));
        } finally {
          FlutterError.onError = previousFlutterError;
          PlatformDispatcher.instance.onError = previousPlatformError;
          AppLogger.outputSink = null;
          AppLogger.debugModeOverride = null;
        }
      });
    },
  );
}
