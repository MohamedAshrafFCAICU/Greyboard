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

    final String baseResolved;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      baseResolved = trimmed;
    } else {
      final effectiveOrigin = ApiConstants.normalizeBaseUrl(
        origin ?? ApiConstants.baseUrl,
      );
      final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
      baseResolved = '$effectiveOrigin$cleanPath';
    }

    final version = cacheBustVersion?.trim();
    if (version == null || version.isEmpty) {
      return baseResolved;
    }

    final separator = baseResolved.contains('?') ? '&' : '?';
    return '$baseResolved${separator}v=${Uri.encodeQueryComponent(version)}';
  }
}
