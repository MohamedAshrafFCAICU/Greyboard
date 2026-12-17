import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/api_constants.dart';
import 'package:grey_board/core/network/auth_interceptor.dart';
import 'package:grey_board/core/services/i_notification_service.dart';
import 'package:grey_board/core/services/notification_service.dart';
import 'package:grey_board/core/services/notifications_refresh_bus.dart';
import 'package:grey_board/core/services/optional/fcm_push_coordinator.dart';
import 'package:grey_board/core/services/optional/i_fcm_push_service.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/mocks.dart';

void main() {
  late MockFcmPushService fcmPushService;
  late MockNotificationService notificationService;
  late MockStorageService storageService;
  late MockApiClient apiClient;
  late MockDio dio;
  late NotificationsRefreshBus refreshBus;
  late StreamController<String> tokenRefreshCtrl;
  late StreamController<FcmIncomingMessage> foregroundCtrl;
  late StreamController<FcmIncomingMessage> openedAppCtrl;
  late List<String> navigatedRoutes;
  late DateTime fakeNowUtc;
  late bool isAuthed;
  late bool isAdmin;
  late FcmPushCoordinator coordinator;

  setUpAll(() {
    registerFallbackValue(Options());
  });

  setUp(() {
    fcmPushService = MockFcmPushService();
    notificationService = MockNotificationService();
    storageService = MockStorageService();
    apiClient = MockApiClient();
    dio = MockDio();
    fakeNowUtc = DateTime.utc(2026, 12, 16, 12, 0, 0);
    refreshBus = NotificationsRefreshBus(nowUtc: () => fakeNowUtc);
    tokenRefreshCtrl = StreamController<String>.broadcast();
    foregroundCtrl = StreamController<FcmIncomingMessage>.broadcast();
    openedAppCtrl = StreamController<FcmIncomingMessage>.broadcast();
    navigatedRoutes = <String>[];
    isAuthed = true;
    isAdmin = false;

    when(() => apiClient.dio).thenReturn(dio);
    when(() => fcmPushService.init()).thenAnswer((_) async {});
    when(() => fcmPushService.onTokenRefresh)
        .thenAnswer((_) => tokenRefreshCtrl.stream);
    when(() => fcmPushService.onForegroundMessage)
        .thenAnswer((_) => foregroundCtrl.stream);
    when(() => fcmPushService.onMessageOpenedApp)
        .thenAnswer((_) => openedAppCtrl.stream);
    when(() => fcmPushService.consumeInitialMessage()).thenReturn(null);
    when(() => storageService.getFcmRegisteredMeta()).thenReturn(null);
    when(() => storageService.getDeviceId()).thenReturn('dev-uuid-1');
    when(() => storageService.getLanguage()).thenReturn('en');
    when(() => storageService.areNotificationsEnabled()).thenReturn(true);
    when(() => storageService.hasPromptedNotificationPermission())
        .thenReturn(true);
    when(() => storageService.setNotificationPermissionPrompted(any()))
        .thenAnswer((_) async {});
    when(
      () => storageService.saveFcmRegisteredMeta(
        token: any(named: 'token'),
        userId: any(named: 'userId'),
        language: any(named: 'language'),
      ),
    ).thenAnswer((_) async {});
    when(() => storageService.clearFcmRegisteredMeta())
        .thenAnswer((_) async {});
    when(() => notificationService.areNotificationsGranted())
        .thenAnswer((_) async => true);
    when(() => notificationService.requestPermission())
        .thenAnswer((_) async => true);
    when(
      () => notificationService.showNotification(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        payload: any(named: 'payload'),
        channelId: any(named: 'channelId'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => dio.post<void>(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer(
      (_) async => Response<void>(
        requestOptions: RequestOptions(
          path: ApiConstants.notificationDeviceTokens,
        ),
        statusCode: 204,
      ),
    );
    when(() => dio.patch<void>(any(), options: any(named: 'options')))
        .thenAnswer(
          (_) async => Response<void>(
            requestOptions: RequestOptions(path: '/api/notifications/n1/read'),
            statusCode: 204,
          ),
        );

    coordinator = FcmPushCoordinator(
      fcmPushService: fcmPushService,
      notificationService: notificationService,
      storageService: storageService,
      apiClient: apiClient,
      notificationsRefreshBus: refreshBus,
      onNavigate: navigatedRoutes.add,
      isAuthenticatedProvider: () => isAuthed,
      isAdminProvider: () => isAdmin,
      nowUtc: () => fakeNowUtc,
    );
    coordinator.init();
  });

  tearDown(() async {
    await coordinator.dispose();
    await tokenRefreshCtrl.close();
    await foregroundCtrl.close();
    await openedAppCtrl.close();
    refreshBus.dispose();
  });

  group('FcmPushCoordinator', () {
    test('skips permission prompt and token registration entirely for Admin sessions', () async {
      isAdmin = true;
      await coordinator.syncTokenForSession(userId: 'admin-1', isAdmin: true);

      verifyNever(() => notificationService.areNotificationsGranted());
      verifyNever(() => notificationService.requestPermission());
      verifyNever(() => fcmPushService.init());
      verifyNever(() => fcmPushService.getToken());
      verifyNever(
        () => dio.post<void>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      );
    });

    test('requests Android 13+ permission once when not prompted, awaits init completion, and registers token', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final initCompleter = Completer<void>();
      var prompted = false;
      when(() => storageService.hasPromptedNotificationPermission())
          .thenAnswer((_) => prompted);
      when(() => storageService.setNotificationPermissionPrompted(any()))
          .thenAnswer((inv) async {
            prompted = inv.positionalArguments.first as bool;
          });
      when(() => notificationService.areNotificationsGranted())
          .thenAnswer((_) async => false);
      when(() => notificationService.requestPermission())
          .thenAnswer((_) async => false);
      when(() => fcmPushService.init()).thenAnswer((_) => initCompleter.future);
      when(() => fcmPushService.getToken()).thenAnswer((_) async => 'tok-late');

      final syncFuture = coordinator.syncTokenForSession(
        userId: 'user-99',
        isAdmin: false,
      );
      await Future<void>.delayed(Duration.zero);

      // Should not call getToken() until initCompleter finishes.
      verifyNever(() => fcmPushService.getToken());

      initCompleter.complete();
      await syncFuture;

      verify(() => notificationService.areNotificationsGranted()).called(1);
      verify(() => notificationService.requestPermission()).called(1);
      verify(() => storageService.setNotificationPermissionPrompted(true))
          .called(1);
      verify(
        () => dio.post<void>(
          ApiConstants.notificationDeviceTokens,
          data: {
            'token': 'tok-late',
            'platform': 'Android',
            'deviceId': 'dev-uuid-1',
          },
          options: any(named: 'options'),
        ),
      ).called(1);

      // Second sync does not re-prompt even though permission was denied.
      await coordinator.syncTokenForSession(userId: 'user-99', isAdmin: false);
      verifyNoMoreInteractions(notificationService);
    });

    test('never leaks uncaught zoned TimeoutException when getToken throws or times out', () async {
      final uncaughtErrors = <Object>[];
      when(() => fcmPushService.getToken()).thenThrow(
        TimeoutException('Future not completed', const Duration(seconds: 5)),
      );

      await runZonedGuarded(
        () => coordinator.syncTokenForSession(userId: 'user-1', isAdmin: false),
        (error, _) => uncaughtErrors.add(error),
      );

      expect(uncaughtErrors, isEmpty);
      verifyNever(
        () => dio.post<void>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      );
    });

    test('registers device token once, deduplicates identical meta, and re-registers on user change or rotation', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      when(() => fcmPushService.getToken())
          .thenAnswer((_) async => 'fcm-tok-1');

      await coordinator.syncTokenForSession(userId: 'user-1', isAdmin: false);

      verify(
        () => dio.post<void>(
          ApiConstants.notificationDeviceTokens,
          data: {
            'token': 'fcm-tok-1',
            'platform': 'Android',
            'deviceId': 'dev-uuid-1',
          },
          options: any(named: 'options'),
        ),
      ).called(1);
      verify(
        () => storageService.saveFcmRegisteredMeta(
          token: 'fcm-tok-1',
          userId: 'user-1',
          language: 'en',
        ),
      ).called(1);

      // Identical cached token + user skips duplicate POST.
      when(() => storageService.getFcmRegisteredMeta()).thenReturn({
        'token': 'fcm-tok-1',
        'userId': 'user-1',
        'language': 'en',
      });
      await coordinator.syncTokenForSession(userId: 'user-1', isAdmin: false);
      verifyNever(
        () => dio.post<void>(
          ApiConstants.notificationDeviceTokens,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      );

      // Token rotation re-registers automatically.
      tokenRefreshCtrl.add('fcm-tok-2');
      await Future<void>.delayed(Duration.zero);

      verify(
        () => dio.post<void>(
          ApiConstants.notificationDeviceTokens,
          data: {
            'token': 'fcm-tok-2',
            'platform': 'Android',
            'deviceId': 'dev-uuid-1',
          },
          options: any(named: 'options'),
        ),
      ).called(1);
    });

    test('handles foreground push: refreshes bus and shows local alert on greyboard_notifications when enabled', () async {
      var refreshCount = 0;
      final sub = refreshBus.stream.listen((_) => refreshCount++);
      addTearDown(sub.cancel);

      foregroundCtrl.add(
        const FcmIncomingMessage(
          title: 'New Quiz',
          body: 'Midterm live now',
          data: {
            'type': 'QuizLaunched',
            'courseId': 'course-7',
            'notificationId': 'guid-77',
          },
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(refreshCount, equals(1));
      final captured = verify(
        () => notificationService.showNotification(
          id: any(named: 'id'),
          title: 'New Quiz',
          body: 'Midterm live now',
          payload: captureAny(named: 'payload'),
          channelId: NotificationService.fcmChannelId,
        ),
      ).captured;

      final decoded = LocalNotificationTapPayload.tryParse(
        captured.single as String?,
      );
      expect(decoded?.route, equals('/courses/course-7/classwork'));
      expect(decoded?.notificationGuid, equals('guid-77'));

      // Disabled notifications preference suppresses local banner, keeps refresh.
      fakeNowUtc = fakeNowUtc.add(const Duration(seconds: 10));
      when(() => storageService.areNotificationsEnabled()).thenReturn(false);
      foregroundCtrl.add(
        const FcmIncomingMessage(
          title: 'Ignored Banner',
          body: 'Silent refresh only',
          data: {'type': 'NewContent', 'courseId': 'course-7'},
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(refreshCount, equals(2));
      verifyNever(
        () => notificationService.showNotification(
          id: any(named: 'id'),
          title: 'Ignored Banner',
          body: any(named: 'body'),
          payload: any(named: 'payload'),
          channelId: any(named: 'channelId'),
        ),
      );

      // Admin or unauthenticated ignores foreground push completely.
      fakeNowUtc = fakeNowUtc.add(const Duration(seconds: 10));
      isAdmin = true;
      foregroundCtrl.add(
        const FcmIncomingMessage(
          title: 'Admin Ignore',
          body: 'Should not fire',
          data: {'type': 'NewContent', 'courseId': 'course-7'},
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(refreshCount, equals(2));
    });

    test('flushes initial cold-start FCM tap, deduplicates 1500ms, marks read, and handles local taps', () async {
      when(() => fcmPushService.consumeInitialMessage()).thenReturn(
        const FcmIncomingMessage(
          data: {
            'type': 'NewAnnouncementComment',
            'courseId': 'c-10',
            'notificationId': 'notif-guid-1',
          },
        ),
      );

      var refreshCount = 0;
      final sub = refreshBus.stream.listen((_) => refreshCount++);
      addTearDown(sub.cancel);

      coordinator.markReadyAndFlushPending();
      await Future<void>.delayed(Duration.zero);

      expect(navigatedRoutes, equals(['/courses/c-10/announcements']));
      verify(
        () => dio.patch<void>(
          ApiConstants.notificationMarkRead('notif-guid-1'),
          options: any(named: 'options'),
        ),
      ).called(1);
      expect(refreshCount, equals(1));

      // Duplicate tap within 1500ms is ignored.
      openedAppCtrl.add(
        const FcmIncomingMessage(
          data: {
            'type': 'NewAnnouncementComment',
            'courseId': 'c-10',
            'notificationId': 'notif-guid-1',
          },
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(navigatedRoutes, hasLength(1));

      // Local notification tap with notificationGuid marks read & navigates after window.
      fakeNowUtc = fakeNowUtc.add(const Duration(seconds: 2));
      await coordinator.handleLocalNotificationTap(
        const LocalNotificationTapPayload(
          route: '/courses/c-10/grades',
          notificationGuid: 'notif-guid-2',
        ),
      );
      expect(
        navigatedRoutes,
        equals(['/courses/c-10/announcements', '/courses/c-10/grades']),
      );
      verify(
        () => dio.patch<void>(
          ApiConstants.notificationMarkRead('notif-guid-2'),
          options: any(named: 'options'),
        ),
      ).called(1);
    });

    test('unregisterCurrentToken posts with skipAuthRefresh, handles offline errors, and clears meta', () async {
      when(() => storageService.getFcmRegisteredMeta()).thenReturn({
        'token': 'cached-tok',
        'userId': 'user-1',
        'language': 'en',
      });

      await coordinator.unregisterCurrentToken();

      final captured = verify(
        () => dio.post<void>(
          ApiConstants.notificationDeviceTokensUnregister,
          data: {'token': 'cached-tok'},
          options: captureAny(named: 'options'),
        ),
      ).captured;
      final opts = captured.single as Options;
      expect(opts.extra?[AuthInterceptor.skipAuthRefreshExtraKey], isTrue);
      verify(() => storageService.clearFcmRegisteredMeta()).called(1);

      // Offline failure when falling back to fcmPushService.getToken() never throws.
      when(() => storageService.getFcmRegisteredMeta()).thenReturn(null);
      when(() => fcmPushService.getToken()).thenAnswer((_) async => 'live-tok');
      when(
        () => dio.post<void>(
          ApiConstants.notificationDeviceTokensUnregister,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(
            path: ApiConstants.notificationDeviceTokensUnregister,
          ),
          type: DioExceptionType.connectionError,
        ),
      );

      await expectLater(coordinator.unregisterCurrentToken(), completes);
      verify(() => storageService.clearFcmRegisteredMeta()).called(1);
    });
  });
}
