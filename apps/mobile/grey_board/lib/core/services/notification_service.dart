import 'dart:async' show unawaited;
import 'dart:ui' show Brightness, Color;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../utils/logger.dart';
import 'i_notification_service.dart';
import 'storage_service.dart';

class NotificationService implements INotificationService {
  static const String highImportanceChannelId =
      'greyboard_high_importance_channel';
  static const String highImportanceChannelName = 'General Notifications';
  static const String highImportanceChannelDescription =
      'High-importance app notifications and reminders';
  static const String fcmChannelId = 'greyboard_notifications';
  static const String fcmChannelName = 'Push Notifications';
  static const String fcmChannelDescription =
      'Real-time course and system push notifications';
  static const String launchChannelName =
      'com.fcai.greyboard/notifications_launch';
  static const String clearLaunchIntentMethod = 'clearLaunchNotificationIntent';
  static const Color monochromeNotificationColor = Color(0xFFE4E4E7);
  static const Color monochromeNotificationDarkColor = Color(0xFF111111);
  static const MethodChannel _launchChannel = MethodChannel(launchChannelName);

  final FlutterLocalNotificationsPlugin _notificationsPlugin;
  final StorageService? storageService;
  @visibleForTesting
  final Future<void> Function()? onClearNativeLaunchIntent;
  String? _pendingLaunchPayload;

  NotificationService({
    FlutterLocalNotificationsPlugin? notificationsPlugin,
    this.storageService,
    this.onClearNativeLaunchIntent,
  }) : _notificationsPlugin =
           notificationsPlugin ?? FlutterLocalNotificationsPlugin();

  Color _resolveNotificationAccentColor() {
    final rawTheme = storageService?.getTheme()?.trim().toLowerCase();
    if (rawTheme != null && rawTheme.isNotEmpty) {
      if (rawTheme == 'light') return monochromeNotificationColor;
      return monochromeNotificationDarkColor;
    }
    try {
      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      if (brightness == Brightness.dark) {
        return monochromeNotificationDarkColor;
      }
    } catch (_) {
      // Safe fallback in pure-Dart tests without an active WidgetsBinding.
    }
    return monochromeNotificationColor;
  }

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  bool get _isMacOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  Future<void> _clearNativeLaunchIntent() async {
    final customClear = onClearNativeLaunchIntent;
    if (customClear != null) {
      try {
        await customClear();
      } catch (e, stack) {
        AppLogger.error(
          'Failed to clear native notification launch intent: $e',
          e,
          stack,
        );
      }
      return;
    }

    if (!_isAndroid) return;
    try {
      await _launchChannel.invokeMethod<void>(clearLaunchIntentMethod);
    } catch (e, stack) {
      AppLogger.error(
        'Failed to clear Android notification launch intent: $e',
        e,
        stack,
      );
    }
  }

  @override
  Future<void> init({ValueChanged<String?>? onNotificationTap}) async {
    _pendingLaunchPayload = null;

    const androidSettings = AndroidInitializationSettings('ic_stat_greyboard');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Open',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
      linux: linuxSettings,
    );

    await _notificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        onNotificationTap?.call(response.payload);
        unawaited(_clearNativeLaunchIntent());
      },
    );

    if (_isAndroid) {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          highImportanceChannelId,
          highImportanceChannelName,
          description: highImportanceChannelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          fcmChannelId,
          fcmChannelName,
          description: fcmChannelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
    }

    try {
      final launchDetails = await _notificationsPlugin
          .getNotificationAppLaunchDetails();
      if (launchDetails != null && launchDetails.didNotificationLaunchApp) {
        final rawPayload = launchDetails.notificationResponse?.payload?.trim();
        if (rawPayload != null && rawPayload.isNotEmpty) {
          _pendingLaunchPayload = rawPayload;
        }
        await _clearNativeLaunchIntent();
      }
    } catch (e, stack) {
      AppLogger.error(
        'Failed to inspect notification app launch details: $e',
        e,
        stack,
      );
    }
  }

  @override
  String? consumePendingLaunchPayload() {
    final payload = _pendingLaunchPayload;
    _pendingLaunchPayload = null;
    return payload;
  }

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      if (_isAndroid) {
        final androidPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await androidPlugin?.requestNotificationsPermission();
        if (granted != null) return granted;
        return (await androidPlugin?.areNotificationsEnabled()) ?? true;
      }
      if (_isIOS) {
        final iosPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return (await iosPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            false;
      }
      if (_isMacOS) {
        final macPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        return (await macPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            false;
      }
    } catch (e, stack) {
      AppLogger.error(
        'Failed to request notification permission: $e',
        e,
        stack,
      );
    }
    return true;
  }

  @override
  Future<bool> areNotificationsGranted() async {
    if (kIsWeb) return false;
    try {
      if (_isAndroid) {
        final androidPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return (await androidPlugin?.areNotificationsEnabled()) ?? true;
      }
      if (_isIOS) {
        final iosPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final status = await iosPlugin?.checkPermissions();
        return status?.isEnabled ?? false;
      }
      if (_isMacOS) {
        final macPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final status = await macPlugin?.checkPermissions();
        return status?.isEnabled ?? false;
      }
    } catch (e, stack) {
      AppLogger.error('Failed to check notification permission: $e', e, stack);
    }
    return true;
  }

  @override
  Future<bool> openNotificationSettings() async {
    if (kIsWeb) return false;
    try {
      if (_isAndroid) {
        final androidPlugin = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final opened = await androidPlugin?.openAppNotificationSettings();
        return opened ?? false;
      }
    } catch (e, stack) {
      AppLogger.error('Failed to open OS notification settings: $e', e, stack);
    }
    return false;
  }

  NotificationDetails _buildNotificationDetails(
    String title, {
    required String body,
    String? channelId,
  }) {
    final normalizedChannel = channelId?.trim();
    final useFcmChannel = normalizedChannel == fcmChannelId;
    final resolvedChannelId =
        (normalizedChannel != null && normalizedChannel.isNotEmpty)
        ? normalizedChannel
        : highImportanceChannelId;
    final resolvedChannelName = useFcmChannel
        ? fcmChannelName
        : highImportanceChannelName;
    final resolvedChannelDescription = useFcmChannel
        ? fcmChannelDescription
        : highImportanceChannelDescription;

    final androidDetails = AndroidNotificationDetails(
      resolvedChannelId,
      resolvedChannelName,
      channelDescription: resolvedChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      color: _resolveNotificationAccentColor(),
      styleInformation: BigTextStyleInformation(body, contentTitle: title),
      ticker: title,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? channelId,
  }) async {
    await _notificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _buildNotificationDetails(
        title,
        body: body,
        channelId: channelId,
      ),
      payload: payload,
    );
  }

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAtUtc,
    String? payload,
  }) async {
    if (kIsWeb) return;
    final utcTarget = scheduledAtUtc.toUtc();
    tz.TZDateTime scheduledDate;
    try {
      scheduledDate = tz.TZDateTime.from(utcTarget, tz.local);
    } catch (_) {
      scheduledDate = tz.TZDateTime.from(utcTarget, tz.UTC);
    }
    if (!scheduledDate.isAfter(tz.TZDateTime.now(scheduledDate.location))) {
      return;
    }

    try {
      await _notificationsPlugin.zonedSchedule(
        id: id,
        scheduledDate: scheduledDate,
        notificationDetails: _buildNotificationDetails(title, body: body),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
      );
    } catch (e, stack) {
      AppLogger.error(
        'Failed to schedule local notification ($id): $e',
        e,
        stack,
      );
    }
  }

  @override
  Future<void> cancel(int id) async {
    await _notificationsPlugin.cancel(id: id);
  }

  @override
  Future<void> cancelAll() async {
    await _notificationsPlugin.cancelAll();
  }
}
