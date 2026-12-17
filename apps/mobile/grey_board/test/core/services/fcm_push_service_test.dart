import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/optional/fcm_push_service.dart';
import 'package:grey_board/core/services/optional/i_fcm_push_service.dart';

void main() {
  group('FcmPushService', () {
    test('shares in-flight init future so late callers await Firebase init completion', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final firebaseReady = Completer<void>();
      final tokenCtrl = StreamController<String>.broadcast();
      final fgCtrl = StreamController<FcmIncomingMessage>.broadcast();
      final openCtrl = StreamController<FcmIncomingMessage>.broadcast();
      addTearDown(() async {
        await tokenCtrl.close();
        await fgCtrl.close();
        await openCtrl.close();
      });

      final service = FcmPushService(
        ensureFirebaseOverride: () => firebaseReady.future,
        fetchTokenOverride: () async => 'fcm-real-token-12345',
        fetchInitialMessageOverride: () async => null,
        tokenRefreshStreamOverride: tokenCtrl.stream,
        foregroundStreamOverride: fgCtrl.stream,
        openedAppStreamOverride: openCtrl.stream,
      );
      addTearDown(service.dispose);

      // Simulate main.dart timing out before init finishes.
      await expectLater(
        service.init().timeout(const Duration(milliseconds: 20)),
        throwsA(isA<TimeoutException>()),
      );
      expect(service.isAvailable, isFalse);

      // Subsequent getToken() awaits the same in-flight init and succeeds.
      final tokenFuture = service.getToken();
      firebaseReady.complete();
      final token = await tokenFuture;

      expect(service.isAvailable, isTrue);
      expect(token, equals('fcm-real-token-12345'));
    });

    test('caches rotated tokens from onTokenRefresh and catches token errors without uncaught zoned exceptions', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final tokenCtrl = StreamController<String>.broadcast();
      final fgCtrl = StreamController<FcmIncomingMessage>.broadcast();
      final openCtrl = StreamController<FcmIncomingMessage>.broadcast();
      addTearDown(() async {
        await tokenCtrl.close();
        await fgCtrl.close();
        await openCtrl.close();
      });

      final service = FcmPushService(
        ensureFirebaseOverride: () async {},
        fetchTokenOverride: () async => throw TimeoutException('slow gms'),
        fetchInitialMessageOverride: () async => null,
        tokenRefreshStreamOverride: tokenCtrl.stream,
        foregroundStreamOverride: fgCtrl.stream,
        openedAppStreamOverride: openCtrl.stream,
      );
      addTearDown(service.dispose);

      final uncaught = <Object>[];
      await runZonedGuarded(() async {
        await service.init();
        final failedToken = await service.getToken();
        expect(failedToken, isNull);

        final emitted = <String>[];
        final sub = service.onTokenRefresh.listen(emitted.add);
        tokenCtrl.add('rotated-token-abc');
        await Future<void>.delayed(Duration.zero);

        expect(emitted, equals(['rotated-token-abc']));
        expect(await service.getToken(), equals('rotated-token-abc'));
        await sub.cancel();
      }, (e, _) => uncaught.add(e));

      expect(uncaught, isEmpty);
    });
  });
}
