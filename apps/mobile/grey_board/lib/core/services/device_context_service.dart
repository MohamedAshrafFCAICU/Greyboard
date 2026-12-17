import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'storage_service.dart';

/// Resolves and caches persistent Greyboard client/device identity headers
/// (`X-Greyboard-Client`, `X-Greyboard-Device-Id`, `X-Greyboard-Device-Name`)
/// without introducing external native device-info plugins.
class DeviceContextService {
  static const MethodChannel defaultChannel = MethodChannel(
    'com.fcai.greyboard/device_info',
  );
  static const int maxDeviceNameLength = 256;

  final StorageService storageService;
  final MethodChannel _channel;
  final TargetPlatform Function() _platformProvider;
  final bool Function() _isWebProvider;

  String? _cachedDeviceName;
  Future<void>? _initFuture;

  DeviceContextService({
    required this.storageService,
    MethodChannel? channel,
    TargetPlatform Function()? platformProvider,
    bool Function()? isWebProvider,
  }) : _channel = channel ?? defaultChannel,
       _platformProvider = platformProvider ?? _defaultPlatform,
       _isWebProvider = isWebProvider ?? _defaultIsWeb;

  static TargetPlatform _defaultPlatform() => defaultTargetPlatform;

  static bool _defaultIsWeb() => kIsWeb;

  String? get deviceId => storageService.getDeviceId()?.trim();

  String get clientPlatform {
    if (!_isWebProvider() && _platformProvider() == TargetPlatform.iOS) {
      return 'FlutteriOS';
    }
    return 'FlutterAndroid';
  }

  String get fallbackDeviceName =>
      clientPlatform == 'FlutteriOS' ? 'iOS Device' : 'Android Device';

  String get deviceName => _cachedDeviceName ?? fallbackDeviceName;

  /// Resolves the native device name once per app launch, strictly sanitizing
  /// it to printable ASCII (`0x20..0x7E`) so HTTP headers remain RFC-safe.
  Future<void> init() => _initFuture ??= _resolveDeviceName();

  Future<void> _resolveDeviceName() async {
    try {
      final raw = await _channel
          .invokeMethod<String>('getDeviceName')
          .timeout(const Duration(milliseconds: 500));
      final sanitized = sanitizeHeaderValue(raw);
      _cachedDeviceName = sanitized ?? fallbackDeviceName;
    } catch (_) {
      _cachedDeviceName = fallbackDeviceName;
    }
  }

  /// Strips non-ASCII / control characters (`0x20..0x7E`), collapses runs of
  /// whitespace, and caps length at [maxDeviceNameLength].
  static String? sanitizeHeaderValue(
    String? raw, {
    int maxLength = maxDeviceNameLength,
  }) {
    if (raw == null) return null;
    final buffer = StringBuffer();
    for (final rune in raw.runes) {
      if (rune >= 0x20 && rune <= 0x7E) {
        buffer.writeCharCode(rune);
      } else {
        buffer.write(' ');
      }
    }
    final collapsed = buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.isEmpty) return null;
    if (collapsed.length <= maxLength) return collapsed;
    return collapsed.substring(0, maxLength).trim();
  }
}
