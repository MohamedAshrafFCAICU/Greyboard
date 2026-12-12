import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, kReleaseMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Central API base URL, timeout durations, header keys, and generic auth paths.
///
/// Precedence: `--dart-define` > non-release `.env` > platform loopback default.
class ApiConstants {
  const ApiConstants._();

  static const String _defineApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );
  static const String _defineLocalApiBaseUrl = String.fromEnvironment(
    'LOCAL_API_BASE_URL',
  );
  static const String _defineApiKey = String.fromEnvironment('API_KEY');
  static const String _defineServerApiKey = String.fromEnvironment(
    'SERVER_API_KEY',
  );

  static String? _readConfig(String key, String compileTimeValue) {
    if (compileTimeValue.trim().isNotEmpty) {
      return compileTimeValue.trim();
    }
    if (!kReleaseMode) {
      try {
        if (dotenv.isInitialized) {
          final raw = dotenv.env[key];
          if (raw != null && raw.trim().isNotEmpty) {
            return raw.trim();
          }
        }
      } catch (_) {}
    }
    return null;
  }

  /// Default compiled production base URL fallback (override via `--dart-define=API_BASE_URL=...`).
  static const String defaultProductionBaseUrl = 'https://api.greyboard.app';

  /// Fast local development server health probe defaults (used by optional RemoteEndpointService).
  static const String healthEndpointPath = '/health';
  static const Duration bootstrapTimeout = Duration(seconds: 3);
  static const Duration localProbeTimeout = Duration(milliseconds: 500);
  static const String localDesktopBaseUrl = 'http://localhost:5112';
  static const String localLoopbackBaseUrl = 'http://127.0.0.1:5112';
  static const String localAndroidEmulatorBaseUrl = 'http://10.0.2.2:5112';

  static String get baseUrl {
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    final configured = _readConfig('API_BASE_URL', _defineApiBaseUrl);
    if (configured != null && configured.isNotEmpty) {
      final normalized = normalizeBaseUrl(configured);
      if (isAndroid &&
          (normalized.contains('localhost') ||
              normalized.contains('127.0.0.1'))) {
        return normalized
            .replaceAll('localhost', '10.0.2.2')
            .replaceAll('127.0.0.1', '10.0.2.2');
      }
      return normalized;
    }

    if (!kReleaseMode) {
      return isAndroid ? localAndroidEmulatorBaseUrl : localDesktopBaseUrl;
    }
    return defaultProductionBaseUrl;
  }

  /// Optional local development server URL from `--dart-define` or non-release `.env`.
  static String? get localBaseUrl {
    final raw = _readConfig('LOCAL_API_BASE_URL', _defineLocalApiBaseUrl);
    return raw == null ? null : normalizeBaseUrl(raw);
  }

  /// Optional gateway API key from `--dart-define` or non-release `.env`.
  static String? get apiKey {
    return _readConfig('API_KEY', _defineApiKey) ??
        _readConfig('SERVER_API_KEY', _defineServerApiKey);
  }

  /// Returns true if [url] points to a local development host (localhost/loopback/emulator).
  static bool isLocalUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    final host = uri?.host.toLowerCase();
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '10.0.2.2' ||
        host == '10.0.3.2';
  }

  /// Normalizes an API base URL by trimming whitespace, trailing slashes, and trailing `/api`.
  static String normalizeBaseUrl(String url) {
    var normalized = url.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.endsWith(prefix)) {
      normalized = normalized.substring(0, normalized.length - prefix.length);
    }
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  // Timeout durations
  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // Correlation & Gateway Headers
  static const String correlationIdHeader = 'X-Correlation-ID';
  static const String deviceIdHeader = 'X-Device-Id';
  static const String apiKeyHeader = 'X-Api-Key';

  // Greyboard API Prefix & Auth Endpoints
  static const String prefix = '/api';
  static const String login = '$prefix/auth/login';
  static const String loginExternal = '$prefix/auth/login/external';
  static const String register = '$prefix/auth/register';
  static const String confirmEmail = '$prefix/auth/confirm-email';
  static const String refreshToken = '$prefix/auth/refresh-token';
  static const String forgotPassword = '$prefix/auth/forgot-password';
  static const String resetPassword = '$prefix/auth/reset-password';
  static const String logout = '$prefix/auth/logout';
  static const String confirmEmailChange = '$prefix/user/confirm-email-change';

  /// Resolves a potentially relative media/asset path against [baseUrl].
  static String? resolveImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final trimmed = url.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$baseUrl$cleanPath';
  }
}
