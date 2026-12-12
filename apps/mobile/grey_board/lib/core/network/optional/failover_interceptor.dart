import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

import '../../constants/api_constants.dart';
import '../../services/optional/remote_endpoint_service.dart';

/// Self-Healing Failover Interceptor:
/// Detects dead-host network failures (timeouts, connection errors, HTTP 502/503/504),
/// triggers RemoteEndpointService discovery and fallback promotion,
/// and transparently retries the failed request once.
class FailoverInterceptor extends Interceptor {
  final RemoteEndpointService remoteEndpointService;
  final Dio dio;
  final Connectivity? connectivity;

  static const String failoverRetriedKey = 'kFailoverRetried';

  FailoverInterceptor({
    required this.remoteEndpointService,
    required this.dio,
    this.connectivity,
  });

  bool _hasIdempotencyKey(RequestOptions options) {
    final headerKey =
        options.headers['Idempotency-Key'] ??
        options.headers['idempotency-key'];
    if (headerKey is String && headerKey.trim().isNotEmpty) {
      return true;
    }
    final data = options.data;
    if (data is Map) {
      final bodyKey = data['idempotencyKey'] ?? data['IdempotencyKey'];
      if (bodyKey is String && bodyKey.trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  bool _isSafeToRetryOnFailover(RequestOptions options, DioException err) {
    final method = options.method.trim().toUpperCase();
    const safeOrIdempotentMethods = {'GET', 'HEAD', 'OPTIONS', 'PUT', 'DELETE'};
    if (safeOrIdempotentMethods.contains(method)) {
      return true;
    }
    if (method == 'POST' || method == 'PATCH') {
      return _hasIdempotencyKey(options);
    }
    return false;
  }

  Future<bool> _isDeviceOffline() async {
    if (connectivity == null) return false;
    try {
      final results = await connectivity!.checkConnectivity();
      return results.isEmpty ||
          results.every((r) => r == ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // 1. Guard against infinite retry loops
    if (err.requestOptions.extra[failoverRetriedKey] == true) {
      return handler.next(err);
    }

    // 2. Identify dead-host failures
    final isDeadHost =
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.connectionError ||
        (err.response != null &&
            (err.response!.statusCode == 502 ||
                err.response!.statusCode == 503 ||
                err.response!.statusCode == 504));

    if (!isDeadHost) {
      return handler.next(err);
    }

    // 2b. Never attempt endpoint failover when the device itself is offline
    if (await _isDeviceOffline()) {
      return handler.next(err);
    }

    // 3. Attempt failover discovery
    final failedUrl = remoteEndpointService.activeBaseUrl;
    await remoteEndpointService.refreshConfig(force: true);

    // If primary manifest URL is identical to the dead host, check fallback array
    if (remoteEndpointService.activeBaseUrl == failedUrl) {
      await remoteEndpointService.promoteFallbackUrl(failedUrl: failedUrl);
    }

    final newBaseUrl = remoteEndpointService.activeBaseUrl;

    // 4. If endpoint changed and request is safe/idempotent to retry,
    // rewrite request and retry transparently. Never replay non-idempotent
    // POST/PATCH requests without an idempotency key on dead-host failover.
    if (newBaseUrl != failedUrl &&
        _isSafeToRetryOnFailover(err.requestOptions, err)) {
      final options = err.requestOptions;
      options.extra[failoverRetriedKey] = true;
      options.baseUrl = newBaseUrl;

      if (options.path.startsWith(failedUrl)) {
        options.path = options.path.replaceFirst(failedUrl, newBaseUrl);
      }

      final newApiKey = remoteEndpointService.activeApiKey;
      if (newApiKey != null && newApiKey.isNotEmpty) {
        options.headers[ApiConstants.apiKeyHeader] = newApiKey;
      } else {
        options.headers.remove(ApiConstants.apiKeyHeader);
      }

      try {
        final response = await dio.fetch(options);
        return handler.resolve(response);
      } catch (retryError) {
        if (retryError is DioException) {
          return handler.next(retryError);
        }
        return handler.next(
          DioException(
            requestOptions: options,
            error: retryError,
            type: DioExceptionType.unknown,
          ),
        );
      }
    }

    // 5. If endpoint did not change, propagate original failure
    return handler.next(err);
  }
}
