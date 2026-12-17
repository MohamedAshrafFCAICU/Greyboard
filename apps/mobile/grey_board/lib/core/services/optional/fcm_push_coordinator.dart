import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

import '../../constants/api_constants.dart';
import '../../network/api_client.dart';
import '../../network/auth_interceptor.dart';
import '../../routing/notification_route_resolver.dart';
import '../../utils/logger.dart';
import '../i_notification_service.dart';
import '../notification_service.dart';
import '../notifications_refresh_bus.dart';
import '../storage_service.dart';
import 'i_fcm_push_service.dart';

/// Coordinates FCM token lifecycle, foreground local alerts, push tap
/// navigation + read-sync, and pre-logout device-token unregistration.
class FcmPushCoordinator {
  static const Duration tapDedupWindow = Duration(milliseconds: 1500);
  static const Duration _shortTimeout = Duration(seconds: 4);

  final IFcmPushService fcmPushService;
  final INotificationService? notificationService;
  final StorageService storageService;
  final ApiClient apiClient;
  final NotificationsRefreshBus notificationsRefreshBus;
  final void Function(String route) onNavigate;
  final bool Function()? isAuthenticatedProvider;
  final bool Function()? isAdminProvider;
  final DateTime Function() _nowUtc;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<FcmIncomingMessage>? _foregroundSub;
  StreamSubscription<FcmIncomingMessage>? _openedAppSub;
  String? _activeUserId;
  bool _activeIsAdmin = false;
  bool _isInitialized = false;
  bool _isRouterReady = false;
  FcmIncomingMessage? _pendingTapMessage;
  LocalNotificationTapPayload? _pendingLocalTap;
  DateTime? _lastTapAtUtc;
  String? _lastTapKey;
  Future<void>? _inFlightSync;

  FcmPushCoordinator({
    required this.fcmPushService,
    required this.storageService,
    required this.apiClient,
    required this.notificationsRefreshBus,
    required this.onNavigate,
    this.notificationService,
    this.isAuthenticatedProvider,
    this.isAdminProvider,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  bool get _isAuthenticated =>
      isAuthenticatedProvider?.call() ??
      (_activeUserId != null && _activeUserId!.isNotEmpty);

  bool get _isAdmin => isAdminProvider?.call() ?? _activeIsAdmin;

  String get _platformName => kIsWeb
      ? 'Web'
      : (defaultTargetPlatform == TargetPlatform.iOS ? 'iOS' : 'Android');

  /// Subscribes to FCM token rotation, foreground alerts, and background taps.
  void init() {
    if (_isInitialized) return;
    _isInitialized = true;
    _tokenRefreshSub = fcmPushService.onTokenRefresh.listen((newToken) {
      final uid = _activeUserId;
      if (uid != null && uid.isNotEmpty && !_isAdmin) {
        unawaited(_runSerializedSync(userId: uid, tokenOverride: newToken));
      }
    });
    _foregroundSub = fcmPushService.onForegroundMessage.listen(
      (msg) => unawaited(_handleForegroundMessage(msg)),
    );
    _openedAppSub = fcmPushService.onMessageOpenedApp.listen(
      (msg) => unawaited(_handleNotificationTapMessage(msg)),
    );
  }

  /// Registers or updates the device's FCM token for non-Admin sessions.
  Future<void> syncTokenForSession({
    required String userId,
    required bool isAdmin,
  }) async {
    if (isAdmin) {
      _activeUserId = null;
      _activeIsAdmin = true;
      AppLogger.log('FCM sync skipped: Admin session.');
      return;
    }
    final uid = userId.trim();
    if (uid.isEmpty) return;
    _activeUserId = uid;
    _activeIsAdmin = false;

    try {
      await _ensureNotificationPermission();
      await fcmPushService.init();
      await _runSerializedSync(userId: uid);
    } catch (e) {
      AppLogger.warning(
        'FCM session sync failed cleanly: ${AppLogger.describeError(e)}',
      );
    }
  }

  Future<void> _ensureNotificationPermission() async {
    final localNotifications = notificationService;
    if (localNotifications == null ||
        !storageService.areNotificationsEnabled() ||
        storageService.hasPromptedNotificationPermission()) {
      return;
    }
    try {
      final alreadyGranted = await localNotifications.areNotificationsGranted();
      if (alreadyGranted) {
        AppLogger.log('OS notification permission already granted.');
        await storageService.setNotificationPermissionPrompted(true);
        return;
      }
      final granted = await localNotifications.requestPermission();
      AppLogger.log(
        'OS notification permission prompt result: '
        '${granted ? 'granted' : 'denied'}.',
      );
      await storageService.setNotificationPermissionPrompted(true);
    } catch (e) {
      AppLogger.warning(
        'OS notification permission check/prompt warning: '
        '${AppLogger.describeError(e)}',
      );
    }
  }

  Future<void> _runSerializedSync({
    required String userId,
    String? tokenOverride,
  }) async {
    try {
      await _inFlightSync;
    } catch (_) {}
    final current = _syncToken(userId: userId, tokenOverride: tokenOverride);
    _inFlightSync = current;
    try {
      await current;
    } finally {
      if (identical(_inFlightSync, current)) _inFlightSync = null;
    }
  }

  Future<void> _syncToken({
    required String userId,
    String? tokenOverride,
  }) async {
    String token = '';
    try {
      token = (tokenOverride ?? await fcmPushService.getToken())?.trim() ?? '';
    } catch (e) {
      AppLogger.warning(
        'FCM token lookup failed: ${AppLogger.describeError(e)}',
      );
      return;
    }
    if (token.isEmpty) {
      AppLogger.warning('FCM token unavailable (null/empty); sync skipped.');
      return;
    }

    final existing = storageService.getFcmRegisteredMeta();
    if (existing != null &&
        existing['token'] == token &&
        existing['userId'] == userId) {
      AppLogger.log(
        'FCM device token already synced (${_maskToken(token)}); skipping POST.',
      );
      return;
    }

    final deviceId = storageService.getDeviceId()?.trim();
    try {
      await apiClient.dio.post<void>(
        ApiConstants.notificationDeviceTokens,
        data: <String, dynamic>{
          'token': token,
          'platform': _platformName,
          if (deviceId != null && deviceId.isNotEmpty) 'deviceId': deviceId,
        },
        options: Options(
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      await storageService.saveFcmRegisteredMeta(
        token: token,
        userId: userId,
        language: storageService.getLanguage(),
      );
      AppLogger.log(
        'FCM device token registered (${_maskToken(token)}, $_platformName).',
      );
    } catch (e) {
      AppLogger.warning(
        'FCM device token POST failed: ${AppLogger.describeError(e)}',
      );
    }
  }

  Future<void> _handleForegroundMessage(FcmIncomingMessage message) async {
    if (!_isAuthenticated || _isAdmin) return;
    notificationsRefreshBus.requestRefresh();

    final localNotifications = notificationService;
    if (!storageService.areNotificationsEnabled() ||
        localNotifications == null) {
      return;
    }

    final target = _extractTarget(message.data);
    final payload = LocalNotificationTapPayload(
      route: target.route,
      notificationGuid: target.notificationGuid,
    ).encode();
    final rawTitle =
        (message.title ??
                _readDataString(message.data, const ['title', 'Title']))
            ?.trim() ??
        '';
    final rawBody =
        (message.body ??
                _readDataString(message.data, const [
                  'body',
                  'Body',
                  'message',
                  'Message',
                ]))
            ?.trim() ??
        '';
    final idSeed = (target.notificationGuid?.isNotEmpty ?? false)
        ? target.notificationGuid.hashCode
        : _nowUtc().millisecondsSinceEpoch;

    try {
      await localNotifications.showNotification(
        id: idSeed & 0x7fffffff,
        title: rawTitle.isNotEmpty ? rawTitle : 'Greyboard',
        body: rawBody,
        payload: payload,
        channelId: NotificationService.fcmChannelId,
      );
    } catch (e) {
      AppLogger.warning(
        'Foreground FCM local notification failed: ${AppLogger.describeError(e)}',
      );
    }
  }

  /// Marks the router mounted and dispatches any cold-start push/local tap.
  void markReadyAndFlushPending() {
    _isRouterReady = true;
    final pendingTap =
        fcmPushService.consumeInitialMessage() ?? _pendingTapMessage;
    _pendingTapMessage = null;
    if (pendingTap != null) {
      unawaited(_handleNotificationTapMessage(pendingTap));
    }

    final pendingLocal = _pendingLocalTap;
    _pendingLocalTap = null;
    if (pendingLocal != null) {
      unawaited(handleLocalNotificationTap(pendingLocal));
    }
  }

  /// Handles a tap on a local notification (including foreground FCM banners).
  Future<void> handleLocalNotificationTap(
    LocalNotificationTapPayload payload,
  ) async {
    if (!_isRouterReady) {
      _pendingLocalTap = payload;
      return;
    }
    if (!_isAuthenticated || _isAdmin) return;
    await _dispatchTap(
      route: payload.route,
      notificationGuid: payload.notificationGuid,
    );
  }

  Future<void> _handleNotificationTapMessage(FcmIncomingMessage message) async {
    if (!_isRouterReady) {
      _pendingTapMessage = message;
      return;
    }
    if (!_isAuthenticated || _isAdmin) return;
    final target = _extractTarget(message.data);
    await _dispatchTap(
      route: target.route,
      notificationGuid: target.notificationGuid,
    );
  }

  Future<void> _dispatchTap({
    required String route,
    String? notificationGuid,
  }) async {
    final cleanGuid = notificationGuid?.trim();
    final dedupKey = (cleanGuid != null && cleanGuid.isNotEmpty)
        ? '$route#$cleanGuid'
        : route;
    final now = _nowUtc();
    if (_lastTapKey == dedupKey &&
        _lastTapAtUtc != null &&
        now.difference(_lastTapAtUtc!) < tapDedupWindow) {
      return;
    }
    _lastTapKey = dedupKey;
    _lastTapAtUtc = now;

    onNavigate(route);

    if (cleanGuid != null && cleanGuid.isNotEmpty) {
      try {
        await apiClient.dio.patch<void>(
          ApiConstants.notificationMarkRead(cleanGuid),
          options: Options(
            sendTimeout: _shortTimeout,
            receiveTimeout: _shortTimeout,
          ),
        );
        notificationsRefreshBus.requestRefresh(minInterval: Duration.zero);
      } catch (e) {
        AppLogger.warning(
          'Best-effort FCM mark-read failed: ${AppLogger.describeError(e)}',
        );
      }
    }
  }

  /// Best-effort pre-wipe token unregister invoked before `logout` clears JWTs.
  Future<void> unregisterCurrentToken() async {
    final wasAdmin = _isAdmin;
    clearSession();
    if (wasAdmin) return;

    var token = storageService.getFcmRegisteredMeta()?['token']?.trim() ?? '';
    if (token.isEmpty) {
      try {
        token =
            (await fcmPushService.getToken().timeout(
              const Duration(seconds: 2),
            ))?.trim() ??
            '';
      } catch (_) {}
    }

    if (token.isNotEmpty) {
      try {
        await apiClient.dio.post<void>(
          ApiConstants.notificationDeviceTokensUnregister,
          data: <String, dynamic>{'token': token},
          options: Options(
            sendTimeout: _shortTimeout,
            receiveTimeout: _shortTimeout,
            extra: const {AuthInterceptor.skipAuthRefreshExtraKey: true},
          ),
        );
        AppLogger.log('FCM device token unregistered (${_maskToken(token)}).');
      } catch (e) {
        AppLogger.warning(
          'FCM token unregister failed (continuing logout): '
          '${AppLogger.describeError(e)}',
        );
      }
    }

    try {
      await storageService.clearFcmRegisteredMeta();
    } catch (_) {}
  }

  /// Clears active in-memory session state without making network calls.
  void clearSession() {
    _activeUserId = null;
    _activeIsAdmin = false;
    _pendingTapMessage = null;
    _pendingLocalTap = null;
  }

  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
    _tokenRefreshSub = null;
    _foregroundSub = null;
    _openedAppSub = null;
  }

  static String _maskToken(String token) {
    if (token.length <= 8) return '***';
    return '${token.substring(0, 6)}...(${token.length}ch)';
  }

  static ({String route, String? notificationGuid}) _extractTarget(
    Map<String, dynamic> data,
  ) {
    final type = _readDataString(data, const ['type', 'Type']);
    final courseId = _readDataString(data, const ['courseId', 'CourseId']);
    final notificationGuid = _readDataString(data, const [
      'notificationId',
      'NotificationId',
    ]);
    final route =
        NotificationRouteResolver.resolveRoute(type, courseId) ??
        _readDataString(data, const ['route', 'Route']) ??
        '/notifications';
    return (route: route, notificationGuid: notificationGuid);
  }

  static String? _readDataString(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final raw = data[key]?.toString().trim();
      if (raw != null && raw.isNotEmpty) return raw;
    }
    return null;
  }
}
