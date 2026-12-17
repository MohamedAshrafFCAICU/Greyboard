import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Ref-counted Android `WindowManager.LayoutParams.FLAG_SECURE` guard and
/// iOS `UIScreen.isCaptured` capture monitor.
///
/// Strictly gated by `preventRecording == true` on protected videos/meetings
/// so documents (PDF, images, text) keep normal screenshot/recording behavior.
class WindowSecurityService {
  static const MethodChannel defaultChannel = MethodChannel(
    'com.fcai.greyboard/window_security',
  );
  static const EventChannel defaultCaptureEventChannel = EventChannel(
    'com.fcai.greyboard/window_security_events',
  );

  final MethodChannel _channel;
  final EventChannel _captureEventChannel;
  final bool Function() _isAndroidPlatform;
  final bool Function() _isIosPlatform;
  final Stream<bool>? captureEventsOverride;
  final Set<String> _activeTokens = <String>{};

  WindowSecurityService({
    MethodChannel? channel,
    EventChannel? captureEventChannel,
    bool Function()? isAndroidPlatform,
    bool Function()? isIosPlatform,
    this.captureEventsOverride,
  }) : _channel = channel ?? defaultChannel,
       _captureEventChannel = captureEventChannel ?? defaultCaptureEventChannel,
       _isAndroidPlatform = isAndroidPlatform ?? _defaultIsAndroidPlatform,
       _isIosPlatform = isIosPlatform ?? _defaultIsIosPlatform;

  static bool _defaultIsAndroidPlatform() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool _defaultIsIosPlatform() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  bool get isSecureActive => _activeTokens.isNotEmpty;

  @visibleForTesting
  int get activeTokenCount => _activeTokens.length;

  /// Acquires `FLAG_SECURE` for [token]. Idempotent per token.
  Future<void> acquireSecureScreen(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) return;
    final wasEmpty = _activeTokens.isEmpty;
    _activeTokens.add(trimmed);
    if (wasEmpty) {
      await _setNativeSecureScreen(true);
    }
  }

  /// Releases `FLAG_SECURE` for [token]; clears native flag when last token exits.
  Future<void> releaseSecureScreen(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) return;
    final removed = _activeTokens.remove(trimmed);
    if (removed && _activeTokens.isEmpty) {
      await _setNativeSecureScreen(false);
    }
  }

  /// Force-clears all active security locks (e.g. on logout / session switch).
  Future<void> clearAll() async {
    final hadTokens = _activeTokens.isNotEmpty;
    _activeTokens.clear();
    if (hadTokens) {
      await _setNativeSecureScreen(false);
    }
  }

  /// Checks whether iOS `UIScreen.main.isCaptured` is currently active.
  Future<bool> isScreenCaptured() async {
    if (!_isIosPlatform()) return false;
    try {
      final result = await _channel.invokeMethod<bool>('isScreenCaptured');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Broadcasts iOS `UIScreen.capturedDidChangeNotification` state changes.
  /// Emits an empty stream on Android/Web/tests without registered plugins.
  Stream<bool> get screenCaptureChanges {
    final override = captureEventsOverride;
    if (override != null) return override;
    if (!_isIosPlatform()) return const Stream<bool>.empty();
    return _captureEventChannel
        .receiveBroadcastStream()
        .map((event) => event == true)
        .handleError((Object _) {});
  }

  Future<void> _setNativeSecureScreen(bool enabled) async {
    if (!_isAndroidPlatform()) return;
    try {
      await _channel.invokeMethod<void>('setSecureScreen', <String, dynamic>{
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Safe no-op in unit/widget tests without registered native plugins.
    } catch (_) {
      // Keep UI responsive even if window surface is already tearing down.
    }
  }
}
