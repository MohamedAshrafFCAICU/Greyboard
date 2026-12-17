import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Requests runtime camera & microphone permissions for embedded Live Sessions
/// over `com.fcai.greyboard/media_permissions` without pulling third-party
/// Kotlin-plugin wrappers that conflict with AGP `9.3.1` built-in Kotlin.
class LiveMediaPermissionsService {
  static const MethodChannel defaultChannel = MethodChannel(
    'com.fcai.greyboard/media_permissions',
  );

  final MethodChannel _channel;
  final Future<bool> Function()? requestOverride;
  final bool Function()? isSupportedPlatformOverride;

  LiveMediaPermissionsService({
    MethodChannel? channel,
    this.requestOverride,
    this.isSupportedPlatformOverride,
  }) : _channel = channel ?? defaultChannel;

  bool get _isSupportedPlatform =>
      isSupportedPlatformOverride?.call() ??
      (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS));

  Future<bool> hasCameraAndMicrophonePermissions() async {
    if (!_isSupportedPlatform) return true;
    try {
      final result = await _channel.invokeMethod<bool>(
        'checkLiveSessionPermissions',
      );
      return result ?? false;
    } on MissingPluginException {
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Ensures both camera and microphone permissions are granted before opening
  /// the live meeting WebView.
  Future<bool> ensureCameraAndMicrophonePermissions() async {
    final override = requestOverride;
    if (override != null) return override();
    if (!_isSupportedPlatform) return true;
    try {
      final result = await _channel.invokeMethod<bool>(
        'requestLiveSessionPermissions',
      );
      return result ?? false;
    } on MissingPluginException {
      // Safe fallback in unit/widget tests without registered native plugins.
      return true;
    } catch (_) {
      return false;
    }
  }
}
