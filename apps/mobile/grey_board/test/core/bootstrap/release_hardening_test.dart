import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/services/optional/remote_endpoint_service.dart';
import 'package:grey_board/core/utils/logger.dart';
import 'package:grey_board/main.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

class _FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      store.remove(key);
    } else {
      store[key] = value;
    }
  }
}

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

    test('RemoteEndpointService honors explicit .env API_BASE_URL over stale cached 10.0.2.2 and skips local hijack', () async {
      dotenv.loadFromString(
        envString: 'API_BASE_URL=https://greyboard.runasp.net\nGOOGLE_SERVER_CLIENT_ID=client-id-123\n',
      );
      addTearDown(dotenv.clean);

      expect(ApiConstants.hasConfiguredBaseUrl, isTrue);
      expect(ApiConstants.baseUrl, equals('https://greyboard.runasp.net'));
      expect(ApiConstants.googleServerClientId, equals('client-id-123'));

      final storage = _FakeSecureStorage();
      storage.store[StorageKeys.remoteEndpointBaseUrlKey] =
          'http://10.0.2.2:5112';

      final probeDio = _MockDio();
      when(() => probeDio.get<dynamic>(any())).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: RequestOptions(path: '/health'),
          statusCode: 200,
        ),
      );

      final service = RemoteEndpointService(
        secureStorage: storage,
        config: RemoteEndpointConfig(
          defaultProductionBaseUrl: ApiConstants.baseUrl,
        ),
        localProbeDio: probeDio,
      );

      await service.init(awaitLocalProbe: true);

      expect(service.activeBaseUrl, equals('https://greyboard.runasp.net'));
      expect(service.isUsingLocalOverride, isFalse);
      verifyNever(() => probeDio.get<dynamic>(any()));
    });

    test(
      'AppLogger.info emits [APP_INFO] diagnostic line cleanly in debug mode',
      () {
        final capturedLines = <String>[];
        AppLogger.debugModeOverride = true;
        AppLogger.outputSink = capturedLines.add;
        try {
          AppLogger.info('Active API base URL: https://greyboard.runasp.net');
          expect(
            capturedLines.single,
            contains(
              '[APP_INFO]: Active API base URL: https://greyboard.runasp.net',
            ),
          );
        } finally {
          AppLogger.outputSink = null;
          AppLogger.debugModeOverride = null;
        }
      },
    );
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
