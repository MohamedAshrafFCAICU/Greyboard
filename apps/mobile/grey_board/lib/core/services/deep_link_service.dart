import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

import '../utils/logger.dart';
import '../widgets/rbac_guard.dart';

/// Handles cold-start and warm-resume deep links via `app_links` with 1500ms
/// deduplication and deferred initial-link buffering until auth restoration ends.
class DeepLinkService {
  final AppLinks _appLinks;
  final void Function(String route) onNavigate;

  StreamSubscription<Uri>? _linkSub;
  String? _pendingInitialRoute;
  bool _isReadyForInitialDispatch = false;
  DateTime? _lastHandledAt;
  String? _lastHandledTarget;

  DeepLinkService({AppLinks? appLinks, required this.onNavigate})
    : _appLinks = appLinks ?? AppLinks();

  /// Translates an incoming [Uri] (`https://.../confirm-email?code=...` or
  /// `greyboard://confirm-email?code=...`) into an internal `GoRouter` path
  /// preserving allowed query parameters. Returns `null` for unsupported URIs
  /// (such as OAuth callbacks on `com.fcai.greyboard://auth`).
  static String? toAppRoute(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    // Ignore OAuth callback URIs handled by flutter_web_auth_2.
    if (scheme == 'com.fcai.greyboard') {
      return null;
    }

    String rawPath;
    if (scheme == 'greyboard') {
      final hostPart = uri.host.trim();
      final pathPart = uri.path.trim();
      if (hostPart.isNotEmpty) {
        rawPath = '/$hostPart$pathPart';
      } else {
        rawPath = pathPart;
      }
    } else if (scheme == 'http' || scheme == 'https') {
      rawPath = uri.path;
    } else {
      return null;
    }

    final normalizedPath = RbacGuard.normalizePath(rawPath).toLowerCase();
    const supportedPaths = <String>{
      '/confirm-email',
      '/reset-password',
      '/confirm-email-change',
      '/forgetpass',
      '/login',
      '/signup',
    };

    if (!supportedPaths.contains(normalizedPath)) {
      return null;
    }

    final code = uri.queryParameters['code']?.trim();
    final email = uri.queryParameters['email']?.trim();
    final queryParams = <String, String>{
      if (code != null && code.isNotEmpty) 'code': code,
      if (email != null && email.isNotEmpty) 'email': email,
    };
    if (queryParams.isNotEmpty) {
      return Uri(path: normalizedPath, queryParameters: queryParams).toString();
    }
    return normalizedPath;
  }

  /// Captures the cold-launch link and begins listening for warm links.
  Future<void> init() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        final route = toAppRoute(initialUri);
        if (route != null) {
          _pendingInitialRoute = route;
        }
      }
    } catch (e) {
      AppLogger.warning(
        '[DeepLinkService] Initial link lookup warning: '
        '${AppLogger.describeError(e)}',
      );
    }

    _linkSub?.cancel();
    _linkSub = _appLinks.uriLinkStream.listen(
      (uri) {
        final route = toAppRoute(uri);
        if (route == null) return;
        if (!_isReadyForInitialDispatch) {
          _pendingInitialRoute = route;
          return;
        }
        _dispatchWithDedup(route);
      },
      onError: (Object error) {
        AppLogger.warning(
          '[DeepLinkService] Stream warning: '
          '${AppLogger.describeError(error)}',
        );
      },
    );
  }

  /// Flushes any buffered cold-launch deep link once `AuthCheckRequested` has
  /// completed so startup auth redirects do not drop `?code=...`.
  void markReadyAndFlushPending() {
    _isReadyForInitialDispatch = true;
    final pending = _pendingInitialRoute;
    _pendingInitialRoute = null;
    if (pending != null) {
      _dispatchWithDedup(pending);
    }
  }

  @visibleForTesting
  void handleUriForTest(Uri uri) {
    final route = toAppRoute(uri);
    if (route == null) return;
    if (!_isReadyForInitialDispatch) {
      _pendingInitialRoute = route;
      return;
    }
    _dispatchWithDedup(route);
  }

  void _dispatchWithDedup(String route) {
    final now = DateTime.now();
    if (_lastHandledTarget == route &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!) < const Duration(milliseconds: 1500)) {
      return;
    }
    _lastHandledTarget = route;
    _lastHandledAt = now;
    onNavigate(route);
  }

  Future<void> dispose() async {
    await _linkSub?.cancel();
    _linkSub = null;
  }
}
