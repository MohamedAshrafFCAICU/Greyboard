import '../constants/api_constants.dart';
import '../services/optional/remote_endpoint_service.dart';

/// Resolves relative static media paths (e.g. `/uploads/profile-pictures/...`)
/// against the active server origin from [RemoteEndpointService] or
/// [ApiConstants.baseUrl], leaving absolute `http(s)` URLs intact and optionally
/// appending a cache-busting query token.
class MediaUrlResolver {
  final RemoteEndpointService? remoteEndpointService;

  const MediaUrlResolver({this.remoteEndpointService});

  String get activeOrigin {
    final rawBase =
        remoteEndpointService?.activeBaseUrl ?? ApiConstants.baseUrl;
    return ApiConstants.normalizeBaseUrl(rawBase);
  }

  String? resolve(String? rawUrl, {String? cacheBustVersion}) {
    return resolveWithOrigin(
      rawUrl,
      origin: activeOrigin,
      cacheBustVersion: cacheBustVersion,
    );
  }

  static String? resolveWithOrigin(
    String? rawUrl, {
    String? origin,
    String? cacheBustVersion,
  }) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final String rawBaseResolved;
    final normalizedPath = trimmed.replaceAll('\\', '/');
    if (normalizedPath.startsWith('http://') ||
        normalizedPath.startsWith('https://')) {
      rawBaseResolved = normalizedPath;
    } else {
      final effectiveOrigin = ApiConstants.normalizeBaseUrl(
        origin ?? ApiConstants.baseUrl,
      );
      final cleanPath = normalizedPath.startsWith('/')
          ? normalizedPath
          : '/$normalizedPath';
      rawBaseResolved = '$effectiveOrigin$cleanPath';
    }

    final baseResolved = _encodePathSafely(rawBaseResolved);

    final version = cacheBustVersion?.trim();
    if (version == null || version.isEmpty) {
      return baseResolved;
    }

    final separator = baseResolved.contains('?') ? '&' : '?';
    return '$baseResolved${separator}v=${Uri.encodeQueryComponent(version)}';
  }

  /// Safely percent-encodes spaces and special characters in URL path segments
  /// (e.g. `/uploads/courses/Default Covers/Default Image1.png`) without
  /// double-encoding already-escaped `%XX` sequences.
  static String _encodePathSafely(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.hasAuthority) {
      try {
        final segments = uri.pathSegments;
        return uri.replace(pathSegments: segments).toString();
      } catch (_) {
        // Fallback when a path segment contains an unescaped '%' literal.
      }
    }
    final queryIdx = url.indexOf('?');
    final fragIdx = url.indexOf('#');
    final splitIdx = switch ((queryIdx, fragIdx)) {
      (-1, -1) => url.length,
      (final q, -1) => q,
      (-1, final f) => f,
      (final q, final f) => q < f ? q : f,
    };
    final pathPart = url.substring(0, splitIdx);
    final suffixPart = url.substring(splitIdx);
    final encodedPath = pathPart.replaceAll(' ', '%20');
    return '$encodedPath$suffixPart';
  }
}
