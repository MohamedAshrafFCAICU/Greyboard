import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Ref-counted Android `WindowManager.LayoutParams.FLAG_SECURE` guard.
///
/// Strictly gated by `preventRecording == true` on protected videos/meetings
/// so documents (PDF, images, text) keep normal screenshot/recording behavior.
class WindowSecurityService {
  static const MethodChannel defaultChannel = MethodChannel(
    'com.fcai.greyboard/window_security',
  );

  final MethodChannel _channel;
  final bool Function() _isAndroidPlatform;
  final Set<String> _activeTokens = <String>{};

  WindowSecurityService({
    MethodChannel? channel,
    bool Function()? isAndroidPlatform,
  }) : _channel = channel ?? defaultChannel,
       _isAndroidPlatform = isAndroidPlatform ?? _defaultIsAndroidPlatform;

  static bool _defaultIsAndroidPlatform() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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
