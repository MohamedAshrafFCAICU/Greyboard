import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

import '../../utils/logger.dart';
import 'i_fcm_push_service.dart';

/// Top-level background FCM message handler required by `firebase_messaging`.
///
/// The backend sends a hybrid Notification + Data payload, so Android/iOS OS
/// trays display background/terminated banners automatically using
/// `greyboard_high_importance_channel`. This entry point keeps the isolate
/// safe and prevents missing-handler warnings.
@pragma('vm:entry-point')
Future<void> greyboardFcmBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Graceful no-op when native Firebase config is absent.
  }
}

/// Concrete [IFcmPushService] backed by `firebase_core` & `firebase_messaging`.
///
/// Strictly avoids `dart:io` (uses `kIsWeb` + `defaultTargetPlatform`) and
/// degrades cleanly into a no-op on desktop platforms or when native Firebase
/// config (`google-services.json` / `GoogleService-Info.plist`) is absent.
class FcmPushService implements IFcmPushService {
  final StreamController<String> _tokenRefreshController =
      StreamController<String>.broadcast();
  final StreamController<FcmIncomingMessage> _foregroundController =
      StreamController<FcmIncomingMessage>.broadcast();
  final StreamController<FcmIncomingMessage> _openedAppController =
      StreamController<FcmIncomingMessage>.broadcast();

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  FcmIncomingMessage? _initialTapMessage;
  String? _latestToken;
  bool _isAvailable = false;
  bool _isInitialized = false;

  @override
  bool get isAvailable => _isAvailable;

  @override
  String get platformName {
    if (kIsWeb) return 'Web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => 'iOS',
      _ => 'Android',
    };
  }

  @override
  String get defaultDeviceName {
    if (kIsWeb) return 'Web Browser';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'iOS Device',
      TargetPlatform.macOS => 'macOS Device',
      _ => 'Android Device',
    };
  }

  bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  Stream<String> get onTokenRefresh => _tokenRefreshController.stream;

  @override
  Stream<FcmIncomingMessage> get onForegroundMessage =>
      _foregroundController.stream;

  @override
  Stream<FcmIncomingMessage> get onMessageOpenedApp =>
      _openedAppController.stream;

  @override
  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    if (!_isSupportedPlatform) {
      AppLogger.log(
        'FCM push disabled: unsupported platform ($defaultTargetPlatform).',
      );
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      FirebaseMessaging.onBackgroundMessage(greyboardFcmBackgroundHandler);

      final messaging = FirebaseMessaging.instance;

      // Prevent duplicate foreground OS banners on Apple platforms when
      // in-app realtime notifications handle foreground alerts.
      if (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: false,
          badge: false,
          sound: false,
        );
      }

      _tokenRefreshSub = messaging.onRegistered.listen((token) {
        final trimmed = token.trim();
        if (trimmed.isNotEmpty) {
          _latestToken = trimmed;
          if (!_tokenRefreshController.isClosed) {
            _tokenRefreshController.add(trimmed);
          }
        }
      });

      unawaited(
        messaging.register().catchError((Object e) {
          AppLogger.warning('FCM register() failed: $e');
        }),
      );

      _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
        if (!_foregroundController.isClosed) {
          _foregroundController.add(_toIncomingMessage(message));
        }
      });

      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        if (!_openedAppController.isClosed) {
          _openedAppController.add(_toIncomingMessage(message));
        }
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        _initialTapMessage = _toIncomingMessage(initial);
      }

      _isAvailable = true;
    } catch (e) {
      _isAvailable = false;
      AppLogger.warning(
        'FCM unavailable (Firebase config missing or init failed); '
        'running in safe no-op mode: $e',
      );
    }
  }

  @override
  Future<String?> getToken() async {
    if (!_isAvailable) return null;
    if (_latestToken != null && _latestToken!.isNotEmpty) {
      return _latestToken;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      final tokenFuture = messaging.onRegistered.first.timeout(
        const Duration(seconds: 5),
      );
      await messaging.register();
      final token = (await tokenFuture).trim();
      if (token.isNotEmpty) {
        _latestToken = token;
        return token;
      }
      return null;
    } catch (e) {
      AppLogger.warning('Failed to read FCM device token: $e');
      return null;
    }
  }

  @override
  FcmIncomingMessage? consumeInitialMessage() {
    final msg = _initialTapMessage;
    _initialTapMessage = null;
    return msg;
  }

  FcmIncomingMessage _toIncomingMessage(RemoteMessage message) {
    return FcmIncomingMessage(
      data: Map<String, dynamic>.from(message.data),
      title: message.notification?.title,
      body: message.notification?.body,
    );
  }

  @override
  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
    await _tokenRefreshController.close();
    await _foregroundController.close();
    await _openedAppController.close();
  }
}
