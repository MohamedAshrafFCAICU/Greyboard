import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;

import '../../utils/logger.dart';
import 'i_fcm_push_service.dart';

/// Top-level background FCM message handler required by `firebase_messaging`.
///
/// The backend sends a hybrid Notification + Data payload, so Android/iOS OS
/// trays display background/terminated banners automatically using
/// `greyboard_notifications`. This entry point keeps the isolate safe and
/// prevents missing-handler warnings.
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
  static const Duration _getTokenTimeout = Duration(seconds: 8);

  @visibleForTesting
  final Future<void> Function()? ensureFirebaseOverride;
  @visibleForTesting
  final Future<String?> Function()? fetchTokenOverride;
  @visibleForTesting
  final Future<FcmIncomingMessage?> Function()? fetchInitialMessageOverride;
  @visibleForTesting
  final Stream<String>? tokenRefreshStreamOverride;
  @visibleForTesting
  final Stream<FcmIncomingMessage>? foregroundStreamOverride;
  @visibleForTesting
  final Stream<FcmIncomingMessage>? openedAppStreamOverride;

  final StreamController<String> _tokenRefreshController =
      StreamController<String>.broadcast();
  final StreamController<FcmIncomingMessage> _foregroundController =
      StreamController<FcmIncomingMessage>.broadcast();
  final StreamController<FcmIncomingMessage> _openedAppController =
      StreamController<FcmIncomingMessage>.broadcast();

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<dynamic>? _foregroundSub;
  StreamSubscription<dynamic>? _openedAppSub;

  Future<void>? _initFuture;
  FcmIncomingMessage? _initialTapMessage;
  String? _latestToken;
  bool _isAvailable = false;

  FcmPushService({
    @visibleForTesting this.ensureFirebaseOverride,
    @visibleForTesting this.fetchTokenOverride,
    @visibleForTesting this.fetchInitialMessageOverride,
    @visibleForTesting this.tokenRefreshStreamOverride,
    @visibleForTesting this.foregroundStreamOverride,
    @visibleForTesting this.openedAppStreamOverride,
  });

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
  Future<void> init() => _initFuture ??= _initInternal();

  Future<void> _initInternal() async {
    if (!_isSupportedPlatform) {
      AppLogger.log(
        'FCM push disabled: unsupported platform ($defaultTargetPlatform).',
      );
      return;
    }

    try {
      if (ensureFirebaseOverride != null) {
        await ensureFirebaseOverride!();
      } else {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp();
        }
        FirebaseMessaging.onBackgroundMessage(greyboardFcmBackgroundHandler);
      }

      final hasCustomOverrides =
          ensureFirebaseOverride != null || fetchTokenOverride != null;
      final messaging = hasCustomOverrides ? null : FirebaseMessaging.instance;

      // Prevent duplicate foreground OS banners on Apple platforms when
      // NotificationService handles foreground alerts.
      if (messaging != null &&
          (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.macOS)) {
        await messaging.setForegroundNotificationPresentationOptions(
          alert: false,
          badge: false,
          sound: false,
        );
      }

      // Backend FCM HTTP v1 targets standard FCM registration tokens
      // (`getToken()` / `onTokenRefresh`), whereas `register()`/`onRegistered`
      // in firebase_messaging 17.x emits a Firebase Installation ID (FID).
      final tokenStream =
          tokenRefreshStreamOverride ??
          // ignore: deprecated_member_use
          messaging!.onTokenRefresh;
      _tokenRefreshSub = tokenStream.listen((token) {
        final trimmed = token.trim();
        if (trimmed.isNotEmpty) {
          _latestToken = trimmed;
          AppLogger.log('FCM token refreshed (${_maskToken(trimmed)}).');
          if (!_tokenRefreshController.isClosed) {
            _tokenRefreshController.add(trimmed);
          }
        }
      });

      final fgStream = foregroundStreamOverride ?? FirebaseMessaging.onMessage;
      _foregroundSub = fgStream.listen((message) {
        if (!_foregroundController.isClosed) {
          _foregroundController.add(
            message is FcmIncomingMessage
                ? message
                : _toIncomingMessage(message as RemoteMessage),
          );
        }
      });

      final openStream =
          openedAppStreamOverride ?? FirebaseMessaging.onMessageOpenedApp;
      _openedAppSub = openStream.listen((message) {
        if (!_openedAppController.isClosed) {
          _openedAppController.add(
            message is FcmIncomingMessage
                ? message
                : _toIncomingMessage(message as RemoteMessage),
          );
        }
      });

      if (fetchInitialMessageOverride != null) {
        _initialTapMessage = await fetchInitialMessageOverride!();
      } else if (messaging != null) {
        final initial = await messaging.getInitialMessage();
        if (initial != null) {
          _initialTapMessage = _toIncomingMessage(initial);
        }
      }

      _isAvailable = true;
      AppLogger.log('FCM initialized successfully on $platformName.');
    } catch (e) {
      _isAvailable = false;
      AppLogger.warning(
        'FCM unavailable (Firebase config missing or init failed); '
        'running in safe no-op mode: ${AppLogger.describeError(e)}',
      );
    }
  }

  @override
  Future<String?> getToken() async {
    await init();
    if (!_isAvailable) {
      AppLogger.log('FCM getToken skipped: service unavailable.');
      return null;
    }
    if (_latestToken != null && _latestToken!.isNotEmpty) {
      return _latestToken;
    }

    try {
      final rawToken = await _fetchNativeToken().timeout(_getTokenTimeout);
      final token = rawToken?.trim();
      if (token != null && token.isNotEmpty) {
        _latestToken = token;
        AppLogger.log('FCM token obtained (${_maskToken(token)}).');
        return token;
      }
      AppLogger.warning('FCM getToken returned null/empty token.');
      return null;
    } catch (e) {
      AppLogger.warning(
        'Failed to read FCM device token: ${AppLogger.describeError(e)}',
      );
      return _latestToken;
    }
  }

  Future<String?> _fetchNativeToken() {
    if (fetchTokenOverride != null) {
      return fetchTokenOverride!();
    }
    // ignore: deprecated_member_use
    return FirebaseMessaging.instance.getToken();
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

  static String _maskToken(String token) {
    if (token.length <= 8) return '***';
    return '${token.substring(0, 6)}...(${token.length}ch)';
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
