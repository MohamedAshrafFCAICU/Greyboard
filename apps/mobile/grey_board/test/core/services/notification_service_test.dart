import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/services/i_notification_service.dart';
import 'package:grey_board/core/services/notification_service.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:mocktail/mocktail.dart';

class _MockFlutterLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class _MockAndroidFlutterLocalNotificationsPlugin extends Mock
    implements AndroidFlutterLocalNotificationsPlugin {}

class _MockStorageService extends Mock implements StorageService {}

void main() {
  late _MockFlutterLocalNotificationsPlugin plugin;
  late _MockAndroidFlutterLocalNotificationsPlugin androidPlugin;
  late NotificationService service;

  setUpAll(() {
    registerFallbackValue(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_greyboard'),
      ),
    );
    registerFallbackValue(
      const AndroidNotificationChannel(
        'id',
        'name',
        importance: Importance.max,
      ),
    );
    registerFallbackValue(const NotificationDetails());
  });

  setUp(() {
    plugin = _MockFlutterLocalNotificationsPlugin();
    androidPlugin = _MockAndroidFlutterLocalNotificationsPlugin();
    service = NotificationService(
      notificationsPlugin: plugin,
      onClearNativeLaunchIntent: () async {},
    );

    when(
      () => plugin.initialize(
        settings: any(named: 'settings'),
        onDidReceiveNotificationResponse: any(
          named: 'onDidReceiveNotificationResponse',
        ),
      ),
    ).thenAnswer((_) async => true);
    when(
      () => plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >(),
    ).thenReturn(androidPlugin);
    when(() => androidPlugin.createNotificationChannel(any()))
        .thenAnswer((_) async {});
    when(() => plugin.getNotificationAppLaunchDetails())
        .thenAnswer((_) async => null);
    when(
      () => plugin.show(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
  });

  group('NotificationService', () {
    test('creates both greyboard_high_importance_channel and greyboard_notifications on Android init', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      await service.init();

      final channels = verify(
        () => androidPlugin.createNotificationChannel(captureAny()),
      ).captured.cast<AndroidNotificationChannel>();

      expect(
        channels.map((c) => c.id),
        containsAll([
          NotificationService.highImportanceChannelId,
          NotificationService.fcmChannelId,
        ]),
      );

      final fcmChannel = channels.firstWhere(
        (c) => c.id == NotificationService.fcmChannelId,
      );
      expect(fcmChannel.importance, equals(Importance.max));
      expect(fcmChannel.playSound, isTrue);
      expect(fcmChannel.enableVibration, isTrue);
    });

    test(
      'showNotification targets requested channelId (greyboard_notifications)',
      () async {
        await service.showNotification(
          id: 101,
          title: 'Assignment Posted',
          body: 'HW 1 is due Friday',
          payload: '{"route":"/courses/c1/classwork"}',
          channelId: NotificationService.fcmChannelId,
        );

        final captured = verify(
          () => plugin.show(
            id: 101,
            title: 'Assignment Posted',
            body: 'HW 1 is due Friday',
            notificationDetails: captureAny(named: 'notificationDetails'),
            payload: '{"route":"/courses/c1/classwork"}',
          ),
        ).captured;

        final details = captured.single as NotificationDetails;
        expect(
          details.android?.channelId,
          equals(NotificationService.fcmChannelId),
        );
        expect(details.android?.importance, equals(Importance.max));
        expect(details.android?.color, equals(const Color(0xFFE4E4E7)));
        expect(
          details.android?.styleInformation,
          isA<BigTextStyleInformation>()
              .having((s) => s.bigText, 'bigText', 'HW 1 is due Friday')
              .having(
                (s) => s.contentTitle,
                'contentTitle',
                'Assignment Posted',
              ),
        );
      },
    );

    test('showNotification uses Light #E4E4E7 vs Dark/OLED #111111 accent from StorageService', () async {
      final mockStorage = _MockStorageService();
      final themedService = NotificationService(
        notificationsPlugin: plugin,
        storageService: mockStorage,
        onClearNativeLaunchIntent: () async {},
      );

      when(() => mockStorage.getTheme()).thenReturn('light');
      await themedService.showNotification(
        id: 201,
        title: 'Light',
        body: 'Light accent',
      );

      when(() => mockStorage.getTheme()).thenReturn('dark');
      await themedService.showNotification(
        id: 202,
        title: 'OLED',
        body: 'Dark accent',
      );

      final captured = verify(
        () => plugin.show(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          notificationDetails: captureAny(named: 'notificationDetails'),
          payload: any(named: 'payload'),
        ),
      ).captured;

      final lightDetails = captured[0] as NotificationDetails;
      final darkDetails = captured[1] as NotificationDetails;
      expect(lightDetails.android?.color, equals(const Color(0xFFE4E4E7)));
      expect(darkDetails.android?.color, equals(const Color(0xFF111111)));
    });
  });

  group('LocalNotificationTapPayload', () {
    test('round-trips route, notificationId, and notificationGuid', () {
      const original = LocalNotificationTapPayload(
        route: '/courses/c1/announcements',
        notificationId: 7,
        notificationGuid: 'guid-1234',
      );

      final encoded = original.encode();
      final decoded = LocalNotificationTapPayload.tryParse(encoded);

      expect(decoded, isNotNull);
      expect(decoded!.route, equals('/courses/c1/announcements'));
      expect(decoded.notificationId, equals(7));
      expect(decoded.notificationGuid, equals('guid-1234'));
    });

    test('falls back to /notifications when JSON route is empty and omits blank notificationGuid', () {
      final decoded = LocalNotificationTapPayload.tryParse(
        '{"route":"","notificationGuid":"   "}',
      );
      expect(decoded?.route, equals('/notifications'));
      expect(decoded?.notificationGuid, isNull);
    });
  });
}
