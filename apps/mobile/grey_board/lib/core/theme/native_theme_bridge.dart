import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Bridges Flutter's active theme preference to native Android so cold-start
/// splash screens (`UiModeManager` night mode on API 31+ and `SharedPreferences`
/// window background pre-API 31) match the in-app theme instead of always
/// following the OS setting.
class NativeThemeBridge {
  static const MethodChannel channel = MethodChannel(
    'com.fcai.greyboard/theme',
  );

  final MethodChannel _channel;

  const NativeThemeBridge({MethodChannel? methodChannel})
    : _channel = methodChannel ?? channel;

  /// Syncs a raw theme mode string (`light`, `oled`, `obsidianPlum`,
  /// `warmEspresso`, `midnightNordic`, or `system`) to native Android.
  Future<void> syncThemeMode(String mode) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('setAppTheme', {'mode': mode});
    } on MissingPluginException {
      // Safe no-op in tests or environments without the native handler.
    } on PlatformException {
      // Never block or crash theme switching if the platform channel fails.
    }
  }

  /// Convenience helper accepting an [AppThemeMode] directly.
  Future<void> syncAppTheme(AppThemeMode mode) =>
      syncThemeMode(mode.nativeBridgeKey);
}
