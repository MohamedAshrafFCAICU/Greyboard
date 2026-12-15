import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/window_security_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = WindowSecurityService.defaultChannel;

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'ref-counts FLAG_SECURE acquisitions and releases cleanly on Android',
    () async {
      final calls = <bool>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'setSecureScreen') {
              calls.add((call.arguments as Map)['enabled'] as bool);
            }
            return null;
          });

      final service = WindowSecurityService(isAndroidPlatform: () => true);

      await service.acquireSecureScreen('vid_1');
      await service.acquireSecureScreen('vid_1');
      await service.acquireSecureScreen('vid_2');
      expect(service.isSecureActive, isTrue);
      expect(service.activeTokenCount, 2);
      expect(calls, [true]);

      await service.releaseSecureScreen('vid_1');
      expect(service.isSecureActive, isTrue);
      expect(calls, [true]);

      await service.releaseSecureScreen('vid_2');
      expect(service.isSecureActive, isFalse);
      expect(calls, [true, false]);
    },
  );

  test('clearAll resets active flags and stays safe on MissingPluginException or non-Android', () async {
    final calls = <bool>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add((call.arguments as Map)['enabled'] as bool);
          return null;
        });

    final androidService = WindowSecurityService(isAndroidPlatform: () => true);
    await androidService.acquireSecureScreen('vid_1');
    await androidService.clearAll();
    expect(androidService.isSecureActive, isFalse);
    expect(calls, [true, false]);

    // Non-Android never invokes platform channel.
    final iosService = WindowSecurityService(isAndroidPlatform: () => false);
    await iosService.acquireSecureScreen('vid_1');
    await iosService.releaseSecureScreen('vid_1');
    expect(calls, [true, false]);

    // MissingPluginException is swallowed safely.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    final unmocked = WindowSecurityService(isAndroidPlatform: () => true);
    await unmocked.acquireSecureScreen('vid_1');
    await unmocked.clearAll();
    expect(unmocked.isSecureActive, isFalse);
  });
}
