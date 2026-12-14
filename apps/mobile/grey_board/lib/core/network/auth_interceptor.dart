import 'package:dio/dio.dart';

import '../auth/i_token_storage.dart';
import '../constants/api_constants.dart';
import '../services/optional/remote_endpoint_service.dart';
import '../utils/dio_error_parser.dart';
import 'auth_event_bus.dart';

enum _RefreshStatus { succeeded, hardExpired, transientFailure }

class _RefreshOutcome {
  final _RefreshStatus status;
  final String? accessToken;

  const _RefreshOutcome._(this.status, [this.accessToken]);

  const _RefreshOutcome.succeeded(String token)
    : this._(_RefreshStatus.succeeded, token);

  const _RefreshOutcome.hardExpired() : this._(_RefreshStatus.hardExpired);

  const _RefreshOutcome.transientFailure()
    : this._(_RefreshStatus.transientFailure);
}

/// Automatically handles JWT injection, single-flight 401 token refresh,
/// session-epoch isolation, stale-token retry, `FormData.clone()` retry safety,
/// and `429 Retry-After` refresh cooldown.
class AuthInterceptor extends Interceptor {
  static const String authRetriedExtraKey = 'kAuthRetried';
  static const String hostSwitchRetriedExtraKey = 'kHostSwitchRetried';
  static const String skipAuthRefreshExtraKey = 'skipAuthRefresh';
  static const Duration defaultRateLimitCooldown = Duration(seconds: 15);

  /// Default public authentication endpoints that skip token injection and
  /// 401 refresh interception.
  static const Set<String> defaultPublicEndpoints = {
    ApiConstants.login,
    ApiConstants.loginExternal,
    ApiConstants.register,
    ApiConstants.confirmEmail,
    ApiConstants.resendConfirmationEmail,
    ApiConstants.refreshToken,
    ApiConstants.forgotPassword,
    ApiConstants.resetPassword,
    ApiConstants.confirmEmailChange,
    ApiConstants.healthEndpointPath,
    '/auth/login',
    '/auth/login/external',
    '/auth/register',
    '/auth/confirm-email',
    '/auth/resend-confirmation-email',
    '/auth/refresh-token',
    '/auth/forgot-password',
    '/auth/reset-password',
    '/user/confirm-email-change',
  };

  /// Structured backend error codes on refresh rejection that confirm permanent
  /// session revocation or account lockout (non-JSON / WAF / IIS HTML 401/403
  /// responses are treated as transient so valid refresh tokens are preserved).
  static const Set<String> defaultHardLogoutRefreshErrorCodes = {
    'TOKEN_REVOKED',
    'TOKEN_EXPIRED',
    'INVALID_TOKEN',
    'SESSION_EXPIRED',
    'UNAUTHORIZED',
    'INVALID_INPUT',
    'USER_INACTIVE',
    'ACCOUNT_LOCKED',
    DioErrorParser.authSessionCompromisedCode,
  };

  final ITokenStorage tokenStorage;
  final Dio dio;
  final Dio? refreshDio;
  final AuthEventBus authEventBus;
  final RemoteEndpointService? remoteEndpointService;
  final String refreshEndpoint;
  final Set<String> publicEndpoints;
  final Set<String> hardLogoutRefreshErrorCodes;
  final DateTime Function() _now;

  Future<_RefreshOutcome>? _refreshFuture;
  DateTime? _refreshCooldownUntil;

  AuthInterceptor({
    required this.tokenStorage,
    required this.dio,
    this.refreshDio,
    required this.authEventBus,
    this.remoteEndpointService,
    this.refreshEndpoint = ApiConstants.refreshToken,
    Set<String>? publicEndpoints,
    Set<String>? hardLogoutRefreshErrorCodes,
    DateTime Function()? nowProvider,
  }) : publicEndpoints = publicEndpoints ?? defaultPublicEndpoints,
       hardLogoutRefreshErrorCodes =
           hardLogoutRefreshErrorCodes ?? defaultHardLogoutRefreshErrorCodes,
       _now = nowProvider ?? DateTime.now;

  /// Parses numeric `Retry-After` seconds defensively (clamped 5..60s, fallback 15s).
  static Duration parseRetryAfterCooldown(Response<dynamic>? response) {
    final rawHeader = response?.headers.value('retry-after');
    if (rawHeader != null) {
      final parsedSeconds = int.tryParse(rawHeader.trim());
      if (parsedSeconds != null) {
        return Duration(seconds: parsedSeconds.clamp(5, 60));
      }
    }
    return defaultRateLimitCooldown;
  }

  bool isPublicEndpoint(String path) {
    var cleanPath = path.split('?').first.trim().toLowerCase();
    while (cleanPath.endsWith('/') && cleanPath.length > 1) {
      cleanPath = cleanPath.substring(0, cleanPath.length - 1);
    }
    return publicEndpoints.any((endpoint) {
      final norm = endpoint.toLowerCase();
      return cleanPath == norm ||
          cleanPath.endsWith(norm) ||
          cleanPath.startsWith('$norm/');
    });
  }

  bool _isBusinessChangePassword401(DioException err) {
    var cleanPath = err.requestOptions.path
        .split('?')
        .first
        .trim()
        .toLowerCase();
    while (cleanPath.endsWith('/') && cleanPath.length > 1) {
      cleanPath = cleanPath.substring(0, cleanPath.length - 1);
    }
    final isChangePasswordEndpoint =
        cleanPath == ApiConstants.changePassword.toLowerCase() ||
        cleanPath.endsWith('/user/change-password');
    if (!isChangePasswordEndpoint) return false;

    final data = err.response?.data;
    final errorCode = DioErrorParser.extractRefreshErrorCode(data);
    if (errorCode != null && hardLogoutRefreshErrorCodes.contains(errorCode)) {
      return false;
    }

    if (data is! Map) return false;
    final msg = (data['message'] ?? data['Message'] ?? data['detail'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (msg.isEmpty) return false;
    return msg.contains('password') ||
        msg.contains('incorrect') ||
        msg.contains('external login');
  }

  String? _normalizeBearerToken(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.toLowerCase().startsWith('bearer ')) {
      final stripped = trimmed.substring(7).trim();
      return stripped.isEmpty ? null : stripped;
    }
    return trimmed;
  }

  String? _extractRequestBearerToken(Map<String, dynamic> headers) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'authorization') {
        return _normalizeBearerToken(entry.value?.toString());
      }
    }
    return null;
  }

  Future<void> _retryRequestWithToken(
    DioException err,
    ErrorInterceptorHandler handler,
    String accessToken,
  ) async {
    final newAuthHeader = accessToken.startsWith('Bearer ')
        ? accessToken
        : 'Bearer $accessToken';
    final retryHeaders = Map<String, dynamic>.from(err.requestOptions.headers)
      ..['Authorization'] = newAuthHeader;
    final retryExtra = Map<String, dynamic>.from(err.requestOptions.extra)
      ..[authRetriedExtraKey] = true;

    dynamic retryData = err.requestOptions.data;
    if (retryData is FormData) {
      retryData = retryData.clone();
    }

    final retryOptions = err.requestOptions.copyWith(
      headers: retryHeaders,
      extra: retryExtra,
      data: retryData,
    );

    try {
      final retryResponse = await dio.fetch<dynamic>(retryOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      return handler.reject(retryError);
    } catch (retryError) {
      return handler.reject(
        DioException(
          requestOptions: retryOptions,
          error: retryError,
          type: DioExceptionType.unknown,
        ),
      );
    }
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (remoteEndpointService != null) {
      await remoteEndpointService!.ensureInitialProbeSettled();
      final activeBaseUrl = remoteEndpointService!.activeBaseUrl;
      if (activeBaseUrl.isNotEmpty &&
          !options.path.startsWith('http://') &&
          !options.path.startsWith('https://')) {
        options.baseUrl = activeBaseUrl;
      }
      final activeApiKey = remoteEndpointService!.activeApiKey;
      if (activeApiKey != null && activeApiKey.trim().isNotEmpty) {
        options.headers[ApiConstants.apiKeyHeader] = activeApiKey.trim();
      } else {
        options.headers.remove(ApiConstants.apiKeyHeader);
      }
    }

    if (isPublicEndpoint(options.path)) {
      options.headers.remove('Authorization');
      return handler.next(options);
    }

    // If a refresh is already in flight, wait so outgoing requests use the fresh token.
    final pendingRefresh = _refreshFuture;
    if (pendingRefresh != null) {
      try {
        await pendingRefresh;
      } catch (_) {}
    }

    final accessToken = await tokenStorage.getAccessToken();
    if (accessToken == null || accessToken.trim().isEmpty) {
      options.headers.removeWhere((k, _) => k.toLowerCase() == 'authorization');
      return handler.next(options);
    }

    final hasExplicitAuthHeader =
        options.headers['Authorization'] != null &&
        options.headers['Authorization'].toString().trim().isNotEmpty;
    if (!hasExplicitAuthHeader) {
      options.headers['Authorization'] = accessToken.startsWith('Bearer ')
          ? accessToken
          : 'Bearer $accessToken';
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401) {
      return handler.next(err);
    }

    if (err.requestOptions.extra[skipAuthRefreshExtraKey] == true) {
      return handler.next(err);
    }

    if (isPublicEndpoint(err.requestOptions.path)) {
      return handler.next(err);
    }

    if (_isBusinessChangePassword401(err)) {
      return handler.next(err);
    }

    if (err.requestOptions.extra[authRetriedExtraKey] == true) {
      return handler.reject(err);
    }

    // Optional host-switch retry if RemoteEndpointService switched mid-flight.
    if (remoteEndpointService != null &&
        err.requestOptions.extra[hostSwitchRetriedExtraKey] != true) {
      await remoteEndpointService!.ensureInitialProbeSettled();
      final failedBase = err.requestOptions.baseUrl.isNotEmpty
          ? ApiConstants.normalizeBaseUrl(err.requestOptions.baseUrl)
          : '';
      final currentBase = ApiConstants.normalizeBaseUrl(
        remoteEndpointService!.activeBaseUrl,
      );
      if (failedBase.isNotEmpty &&
          currentBase.isNotEmpty &&
          failedBase != currentBase &&
          !err.requestOptions.path.startsWith('http://') &&
          !err.requestOptions.path.startsWith('https://')) {
        final switchedHeaders = Map<String, dynamic>.from(
          err.requestOptions.headers,
        );
        final activeKey = remoteEndpointService!.activeApiKey;
        if (activeKey != null && activeKey.trim().isNotEmpty) {
          switchedHeaders[ApiConstants.apiKeyHeader] = activeKey.trim();
        } else {
          switchedHeaders.remove(ApiConstants.apiKeyHeader);
        }
        final switchedExtra = Map<String, dynamic>.from(
          err.requestOptions.extra,
        )..[hostSwitchRetriedExtraKey] = true;
        final switchedOptions = err.requestOptions.copyWith(
          baseUrl: currentBase,
          headers: switchedHeaders,
          extra: switchedExtra,
        );
        try {
          final retryResponse = await dio.fetch<dynamic>(switchedOptions);
          return handler.resolve(retryResponse);
        } on DioException catch (retryError) {
          return handler.reject(retryError);
        } catch (retryError) {
          return handler.reject(
            DioException(
              requestOptions: switchedOptions,
              error: retryError,
              type: DioExceptionType.unknown,
            ),
          );
        }
      }
    }

    // Stale-token guard: if another request already rotated the token while
    // this request was in flight, retry directly without another refresh call.
    if (_refreshFuture == null) {
      final failedToken = _extractRequestBearerToken(
        err.requestOptions.headers,
      );
      if (failedToken != null) {
        String? storedToken;
        try {
          storedToken = _normalizeBearerToken(
            await tokenStorage.getAccessToken(),
          );
        } catch (_) {}
        if (storedToken != null && storedToken != failedToken) {
          return _retryRequestWithToken(err, handler, storedToken);
        }
      }

      // Respect active 429 refresh cooldown without hammering /auth/refresh.
      if (_refreshCooldownUntil != null &&
          _now().isBefore(_refreshCooldownUntil!)) {
        return handler.next(err);
      }
    }

    // Single-flight refresh Future assigned synchronously before any await.
    final inFlight = _refreshFuture ??= _runRefreshSingleFlight();
    final outcome = await inFlight;

    switch (outcome.status) {
      case _RefreshStatus.succeeded:
        final currentToken = await tokenStorage.getAccessToken();
        if (currentToken == null || currentToken.trim().isEmpty) {
          return handler.reject(
            DioException(
              requestOptions: err.requestOptions,
              response: err.response,
              error: 'Session expired. Please log in again.',
              message: 'Session expired. Please log in again.',
              type: DioExceptionType.badResponse,
            ),
          );
        }
        return _retryRequestWithToken(err, handler, currentToken);

      case _RefreshStatus.hardExpired:
        return handler.reject(
          DioException(
            requestOptions: err.requestOptions,
            response: err.response,
            error: 'Session expired. Please log in again.',
            message: 'Session expired. Please log in again.',
            type: DioExceptionType.badResponse,
          ),
        );

      case _RefreshStatus.transientFailure:
        return handler.reject(
          DioException(
            requestOptions: err.requestOptions,
            error: 'Network error during session refresh.',
            message: 'Network error during session refresh.',
            type: DioExceptionType.connectionError,
          ),
        );
    }
  }

  Future<_RefreshOutcome> _runRefreshSingleFlight() async {
    try {
      return await _performRefresh();
    } catch (_) {
      return const _RefreshOutcome.transientFailure();
    } finally {
      _refreshFuture = null;
    }
  }

  Future<_RefreshOutcome> _performRefresh() async {
    final capturedEpoch = authEventBus.sessionEpoch;
    final refreshToken = await tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      if (authEventBus.sessionEpoch == capturedEpoch) {
        await tokenStorage.clearTokens();
        authEventBus.fireUnauthorized(expectedEpoch: capturedEpoch);
      }
      return const _RefreshOutcome.hardExpired();
    }

    final refreshBaseUrl =
        remoteEndpointService?.activeBaseUrl ?? dio.options.baseUrl;
    try {
      final client =
          refreshDio ??
          (Dio(
            BaseOptions(
              baseUrl: refreshBaseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 25),
              sendTimeout: const Duration(seconds: 10),
            ),
          )..httpClientAdapter = dio.httpClientAdapter);

      final activeKey = remoteEndpointService?.activeApiKey;
      final headers = <String, dynamic>{
        'Content-Type': 'application/json',
        if (activeKey != null && activeKey.isNotEmpty)
          ApiConstants.apiKeyHeader: activeKey,
      };

      final response = await client.post<dynamic>(
        refreshEndpoint,
        data: {'refreshToken': refreshToken},
        options: Options(headers: headers),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> refreshData;
        if (response.data is Map) {
          final rawMap = Map<String, dynamic>.from(response.data as Map);
          final nested = rawMap['data'] ?? rawMap['Data'];
          refreshData = nested is Map
              ? Map<String, dynamic>.from(nested)
              : rawMap;
        } else {
          refreshData = <String, dynamic>{};
        }

        final rawAccess =
            refreshData['accessToken'] ??
            refreshData['AccessToken'] ??
            refreshData['access_token'] ??
            refreshData['token'] ??
            refreshData['jwt'];
        final rawRefresh =
            refreshData['refreshToken'] ??
            refreshData['RefreshToken'] ??
            refreshData['refresh_token'];

        final newAccessToken = rawAccess is String ? rawAccess.trim() : null;
        final newRefreshToken = rawRefresh is String ? rawRefresh.trim() : null;

        if (newAccessToken != null && newAccessToken.isNotEmpty) {
          _refreshCooldownUntil = null;
          final effectiveRefreshToken =
              (newRefreshToken != null && newRefreshToken.isNotEmpty)
              ? newRefreshToken
              : refreshToken;
          if (authEventBus.sessionEpoch != capturedEpoch) {
            return const _RefreshOutcome.hardExpired();
          }
          await tokenStorage.saveTokens(
            accessToken: newAccessToken,
            refreshToken: effectiveRefreshToken,
          );
          if (authEventBus.sessionEpoch == capturedEpoch) {
            authEventBus.fireAuthResumed();
          }
          return _RefreshOutcome.succeeded(newAccessToken);
        }
      }

      return const _RefreshOutcome.transientFailure();
    } catch (e) {
      final statusCode = e is DioException ? e.response?.statusCode : null;

      if (statusCode == 429) {
        _refreshCooldownUntil = _now().add(
          parseRetryAfterCooldown((e as DioException).response),
        );
        return const _RefreshOutcome.transientFailure();
      }

      final responseData = e is DioException ? e.response?.data : null;
      final errorCode = DioErrorParser.extractRefreshErrorCode(responseData);
      final isStructuredDotNetAuthRejection = _isDotNetJsonRejection(
        statusCode: statusCode,
        data: responseData,
      );
      final isExplicitAuthRejection =
          ((statusCode == 401 || statusCode == 403) &&
              ((errorCode != null &&
                      hardLogoutRefreshErrorCodes.contains(errorCode)) ||
                  isStructuredDotNetAuthRejection)) ||
          (statusCode == 404 && isStructuredDotNetAuthRejection);

      if (isExplicitAuthRejection) {
        final latestBaseUrl = remoteEndpointService?.activeBaseUrl;
        final hostSwitchedMidRefresh =
            latestBaseUrl != null &&
            ApiConstants.normalizeBaseUrl(latestBaseUrl) !=
                ApiConstants.normalizeBaseUrl(refreshBaseUrl);
        if (hostSwitchedMidRefresh) {
          return const _RefreshOutcome.transientFailure();
        }

        final messageLower = (responseData is Map)
            ? (responseData['message'] ?? responseData['Message'] ?? '')
                  .toString()
                  .toLowerCase()
            : '';
        final reason = errorCode == DioErrorParser.authSessionCompromisedCode
            ? UnauthorizedReason.sessionCompromised
            : (errorCode == 'USER_INACTIVE' ||
                  errorCode == 'ACCOUNT_LOCKED' ||
                  statusCode == 404 ||
                  messageLower.contains('locked') ||
                  messageLower.contains('inactive'))
            ? UnauthorizedReason.accountRevoked
            : UnauthorizedReason.sessionExpired;

        if (authEventBus.sessionEpoch == capturedEpoch) {
          await tokenStorage.clearTokens();
          authEventBus.fireUnauthorized(
            expectedEpoch: capturedEpoch,
            reason: reason,
          );
        }
        return const _RefreshOutcome.hardExpired();
      }

      return const _RefreshOutcome.transientFailure();
    }
  }

  /// Identifies genuine `.NET` `ExceptionHandlerMiddleware` JSON error envelopes
  /// (`ApiResponse` / `ApiExceptionResponse`) vs. non-JSON/HTML WAF or proxy
  /// responses so production `401` rejections without `details`/`code` still
  /// trigger session wipe while transient proxy HTML errors do not.
  bool _isDotNetJsonRejection({int? statusCode, dynamic data}) {
    if (statusCode != 401 && statusCode != 403 && statusCode != 404) {
      return false;
    }
    if (data is! Map) return false;
    final map = Map<String, dynamic>.from(data);
    final rawStatus = map['statusCode'] ?? map['StatusCode'];
    final rawSuccess = map['success'] ?? map['Success'];
    final hasTraceId =
        (map['traceId'] ?? map['TraceId'])?.toString().trim().isNotEmpty ??
        false;
    final hasMessage =
        (map['message'] ?? map['Message'])?.toString().trim().isNotEmpty ??
        false;

    if (rawStatus == statusCode && rawSuccess == false) return true;
    if (hasTraceId && hasMessage) return true;
    return false;
  }
}
