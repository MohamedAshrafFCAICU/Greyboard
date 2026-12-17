import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/device_context_service.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:mocktail/mocktail.dart';

class _MockStorageService extends Mock implements StorageService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DeviceContextService.sanitizeHeaderValue', () {
    test('strips non-ASCII/control characters and collapses whitespace', () {
      expect(
        DeviceContextService.sanitizeHeaderValue(
          '  Samsung\tGalaxy\u2019s\nS24™  🔥  ',
        ),
        'Samsung Galaxy s S24',
      );
      expect(
        DeviceContextService.sanitizeHeaderValue('🔥\u0645\u062d\u0645\u062f'),
        isNull,
      );
      expect(DeviceContextService.sanitizeHeaderValue('   '), isNull);
      expect(DeviceContextService.sanitizeHeaderValue(null), isNull);
    });

    test('caps sanitized header value at 256 ASCII chars', () {
      final longName = 'A' * 300;
      final result = DeviceContextService.sanitizeHeaderValue(longName);
      expect(result, isNotNull);
      expect(result!.length, DeviceContextService.maxDeviceNameLength);
    });
  });

  group('DeviceContextService', () {
    late _MockStorageService storage;

    setUp(() {
      storage = _MockStorageService();
      when(() => storage.getDeviceId()).thenReturn('  dev-abc-123  ');
    });

    test('resolves FlutterAndroid and sanitized MethodChannel name', () async {
      const channel = MethodChannel('test.greyboard/device_info_android');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'getDeviceName') {
              return 'Google  Pixel\n9 Pro™';
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final service = DeviceContextService(
        storageService: storage,
        channel: channel,
        platformProvider: () => TargetPlatform.android,
        isWebProvider: () => false,
      );

      await service.init();

      expect(service.deviceId, 'dev-abc-123');
      expect(service.clientPlatform, 'FlutterAndroid');
      expect(service.deviceName, 'Google Pixel 9 Pro');
    });

    test(
      'resolves FlutteriOS and falls back cleanly on MissingPluginException',
      () async {
        const channel = MethodChannel('test.greyboard/device_info_ios');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              throw MissingPluginException('not registered');
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null);
        });

        final service = DeviceContextService(
          storageService: storage,
          channel: channel,
          platformProvider: () => TargetPlatform.iOS,
          isWebProvider: () => false,
        );

        await service.init();

        expect(service.clientPlatform, 'FlutteriOS');
        expect(service.deviceName, 'iOS Device');
      },
    );
  });
}
