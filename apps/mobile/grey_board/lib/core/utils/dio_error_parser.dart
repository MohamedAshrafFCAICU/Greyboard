import 'dart:io';

import 'package:dio/dio.dart';

import '../l10n/generated/app_localizations.dart';

/// Structured error payload parsed from an ASP.NET Core / Greyboard API [DioException].
class ParsedDioError {
  final String message;
  final String? code;
  final int? statusCode;
  final int? retryAfterSeconds;
  final Map<String, List<String>> fieldErrors;
  final bool shouldSuppressGlobalToast;

  const ParsedDioError({
    required this.message,
    this.code,
    this.statusCode,
    this.retryAfterSeconds,
    this.fieldErrors = const {},
    this.shouldSuppressGlobalToast = false,
  });

  /// Returns the first validation message for [field] (case-insensitive) if present.
  String? firstFieldError(String field) {
    final target = field.trim().toLowerCase();
    for (final entry in fieldErrors.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }
}

class DioErrorParser {
  static const String authSessionCompromisedCode = 'AUTH_SESSION_COMPROMISED';

  static final RegExp _machineCodePattern = RegExp(r'^[A-Z][A-Z0-9_]+$');

  static const Set<String> _debugPayloadKeys = {
    'stacktrace',
    'details',
    'innerexception',
    'exception',
  };

  static const String networkErrorMessage =
      'Unable to connect to the server. Please check your internet connection.';
  static const String rateLimitErrorMessage =
      'Too many requests. Please wait a moment and try again.';
  static const String loginRateLimitErrorMessage =
      'Too many login attempts. Please wait a minute and try again.';
  static const String serverErrorMessage =
      'A server error occurred while processing your request. Please try again later.';
  static const String serviceUnavailableErrorMessage =
      'The server is temporarily unavailable. Please try again shortly.';
  static const String invalidCredentialsMessage = 'Invalid email or password.';
  static const String forbiddenErrorMessage =
      'You do not have permission to perform this action.';
  static const String notFoundErrorMessage =
      'The requested resource was not found.';
  static const String conflictErrorMessage =
      'This action conflicts with the current state.';
  static const String badRequestErrorMessage =
      'Invalid request. Please check your input and try again.';
  static const String validationErrorFallbackMessage =
      'Please review the highlighted fields and try again.';
  static const String sessionExpiredMessage =
      'Your session has expired. Please sign in again.';
  static const String accountLockedMessage =
      'Your account is temporarily locked. Please try again later.';
  static const String accountInactiveMessage =
      'Your account is inactive. Please contact support.';

  static String? _asMachineCode(dynamic raw) {
    if (raw is! String) return null;
    final trimmed = raw.trim().toUpperCase();
    return _machineCodePattern.hasMatch(trimmed) ? trimmed : null;
  }

  /// Strips ASP.NET debug keys (`stackTrace`, `details`, `innerException`,
  /// `exception`) so stack traces never leak into user-facing UI.
  static dynamic _sanitizePayload(dynamic data) {
    if (data is Map) {
      final sanitized = <String, dynamic>{};
      for (final entry in data.entries) {
        final key = entry.key.toString();
        if (_debugPayloadKeys.contains(key.trim().toLowerCase())) {
          continue;
        }
        sanitized[key] = _sanitizePayload(entry.value);
      }
      return sanitized;
    }
    if (data is List) {
      return data.map(_sanitizePayload).toList(growable: false);
    }
    return data;
  }

  /// Parses dual ASP.NET Core validation error payloads into a normalized
  /// `Map<String, List<String>>` keyed by field name:
  /// 1. Service `ValidationException` `List` format:
  ///    `errors: [{ "field": "Email", "message": "...", "attemptedValue": "..." }]`
  /// 2. MVC / FluentValidation `ValidationProblemDetails` `Map` format:
  ///    `errors: { "Email": ["msg1", "msg2"] }`
  static Map<String, List<String>> parseFieldErrors(dynamic rawData) {
    final data = _sanitizePayload(rawData);
    if (data is! Map) return const {};

    final rawErrors = data['errors'] ?? data['Errors'];
    if (rawErrors == null) return const {};

    final result = <String, List<String>>{};

    void addError(String field, String msg) {
      final cleanMsg = msg.trim();
      if (cleanMsg.isEmpty) return;
      final cleanField = field.trim().isEmpty ? '_general' : field.trim();
      final bucket = result.putIfAbsent(cleanField, () => <String>[]);
      if (!bucket.contains(cleanMsg)) {
        bucket.add(cleanMsg);
      }
    }

    if (rawErrors is List) {
      for (final item in rawErrors) {
        if (item is Map) {
          final field =
              (item['field'] ??
                      item['Field'] ??
                      item['propertyName'] ??
                      item['PropertyName'] ??
                      '_general')
                  .toString();
          final message =
              (item['message'] ??
                      item['Message'] ??
                      item['errorMessage'] ??
                      item['ErrorMessage'] ??
                      '')
                  .toString();
          addError(field, message);
        } else if (item != null) {
          addError('_general', item.toString());
        }
      }
    } else if (rawErrors is Map) {
      for (final entry in rawErrors.entries) {
        final field = entry.key.toString();
        final value = entry.value;
        if (value is List) {
          for (final msg in value) {
            if (msg != null) addError(field, msg.toString());
          }
        } else if (value != null) {
          addError(field, value.toString());
        }
      }
    }

    return result.map(
      (key, value) => MapEntry(key, List<String>.unmodifiable(value)),
    );
  }

  static String? _extractBackendMessage(dynamic rawData) {
    final data = _sanitizePayload(rawData);
    if (data is Map) {
      final rawMessage =
          data['message'] ?? data['Message'] ?? data['title'] ?? data['Title'];
      if (rawMessage is List) {
        final joined = rawMessage
            .map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .join('\n');
        if (joined.isNotEmpty) return joined;
      } else if (rawMessage != null) {
        final str = rawMessage.toString().trim();
        if (str.isNotEmpty) return str;
      }

      final nestedError = data['error'] ?? data['Error'];
      if (nestedError is Map) {
        final nestedMsg = nestedError['message'] ?? nestedError['Message'];
        if (nestedMsg != null) {
          final str = nestedMsg.toString().trim();
          if (str.isNotEmpty) return str;
        }
      }

      final detail = data['detail'] ?? data['Detail'];
      if (detail != null) {
        final str = detail.toString().trim();
        if (str.isNotEmpty) return str;
      }
    } else if (data is String) {
      final trimmed = data.trim();
      final lower = trimmed.toLowerCase();
      if (trimmed.isNotEmpty &&
          !trimmed.startsWith('<') &&
          lower != 'rate_limited' &&
          lower != '429') {
        return trimmed;
      }
    }
    return null;
  }

  static bool _isGenericBackendMessage(String? message) {
    if (message == null) return true;
    final lower = message.trim().toLowerCase();
    return lower.isEmpty ||
        lower == 'an error occurred.' ||
        lower == 'an unexpected error occurred.' ||
        lower == 'one or more validation errors occurred.' ||
        lower == 'bad request' ||
        lower == 'bad request.' ||
        lower == 'unauthorized' ||
        lower == 'unauthorized.' ||
        lower == 'forbidden' ||
        lower == 'forbidden.' ||
        lower == 'not found' ||
        lower == 'not found.' ||
        lower == 'conflict' ||
        lower == 'conflict.';
  }

  /// Extracts a normalized uppercase machine error code from top-level
  /// `code`/`Code`/`errorCode` or nested `error.code`/`Error.Code` fields.
  static String? extractErrorCode(dynamic data) {
    if (data is! Map) return null;
    final rawTop =
        data['code'] ?? data['Code'] ?? data['errorCode'] ?? data['ErrorCode'];
    final topCode = _asMachineCode(rawTop?.toString());
    if (topCode != null) return topCode;

    final nested = data['error'] ?? data['Error'];
    if (nested is Map) {
      final rawNested = nested['code'] ?? nested['Code'];
      final nestedCode = _asMachineCode(rawNested?.toString());
      if (nestedCode != null) return nestedCode;
    }
    return _asMachineCode(nested?.toString());
  }

  /// Extracts a machine error code for refresh-token classification, including
  /// `.NET` Development `details`/`Details` (`ExceptionHandlerMiddleware`),
  /// without exposing `details` to UI-facing error messages.
  static String? extractRefreshErrorCode(dynamic data) {
    final direct = extractErrorCode(data);
    if (direct != null) return direct;
    if (data is! Map) return null;
    final rawDetails = data['details'] ?? data['Details'];
    return _asMachineCode(rawDetails?.toString());
  }

  /// Returns true when [response] carries [authSessionCompromisedCode].
  static bool isSessionCompromisedResponse(Response<dynamic>? response) {
    return extractErrorCode(response?.data) == authSessionCompromisedCode;
  }

  /// Suppresses global error toasts for `401`, `403`, `404`, and `422` responses
  /// referencing `'student id'` (handled inline by Join Course / forms).
  static bool shouldSuppressGlobalToast(DioException e) {
    final statusCode = e.response?.statusCode;
    if (statusCode == 401 || statusCode == 403 || statusCode == 404) {
      return true;
    }
    if (statusCode == 422) {
      final message = (_extractBackendMessage(e.response?.data) ?? '')
          .toLowerCase();
      if (message.contains('student id')) return true;
      final fields = parseFieldErrors(e.response?.data);
      for (final entry in fields.entries) {
        if (entry.key.toLowerCase().contains('student') ||
            entry.value.any((m) => m.toLowerCase().contains('student id'))) {
          return true;
        }
      }
    }
    return false;
  }

  static bool isRateLimit(dynamic error) {
    if (error == null) return false;
    final s = error.toString().toLowerCase();
    return s.contains('429') ||
        s.contains('rate_limited') ||
        s.contains('rate limit') ||
        s.contains('throttlerexception') ||
        s.contains('too many requests');
  }

  static bool _hasRateLimitedCode(dynamic data) {
    if (data is! Map) return false;
    final code = extractErrorCode(data);
    final type = data['type']?.toString().trim().toUpperCase();
    return type == 'RATE_LIMITED' || code == 'RATE_LIMITED' || code == '1300';
  }

  static bool _hasPermissionDeniedCode(dynamic data) {
    return extractErrorCode(data) == 'PERMISSION_DENIED';
  }

  static String? _localizeMachineCode(String? code, AppLocalizations? l10n) {
    if (code == null) return null;
    switch (code) {
      case 'TOKEN_REVOKED':
      case 'TOKEN_EXPIRED':
      case 'INVALID_TOKEN':
      case authSessionCompromisedCode:
        return l10n?.sessionExpiredError ?? sessionExpiredMessage;
      case 'ACCOUNT_LOCKED':
        return l10n?.accountLockedError ?? accountLockedMessage;
      case 'USER_INACTIVE':
        return l10n?.accountInactiveError ?? accountInactiveMessage;
      case 'PERMISSION_DENIED':
        return l10n?.forbiddenError ?? forbiddenErrorMessage;
      case 'RATE_LIMITED':
      case 'TOO_MANY_REQUESTS':
        return l10n?.rateLimitError ?? rateLimitErrorMessage;
      case 'VALIDATION_ERROR':
        return l10n?.validationErrorFallback ?? validationErrorFallbackMessage;
      default:
        return null;
    }
  }

  /// Extracts integer seconds from the HTTP `Retry-After` response header.
  static int? extractRetryAfterSeconds(Response<dynamic>? response) {
    final raw = response?.headers.value('retry-after')?.trim();
    if (raw == null || raw.isEmpty) return null;
    final parsed = int.tryParse(raw);
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  /// Parses [e] into a structured [ParsedDioError] carrying localized message,
  /// machine error code, `Retry-After` seconds, dual ASP.NET field errors, and
  /// toast suppression flag.
  static ParsedDioError parse(
    DioException e, {
    String? fallback,
    String? rateLimitFallback,
    AppLocalizations? l10n,
  }) {
    final fieldErrors = parseFieldErrors(e.response?.data);
    final code = extractErrorCode(e.response?.data);
    final retryAfterSeconds = e.response?.statusCode == 429
        ? extractRetryAfterSeconds(e.response)
        : null;
    final message = parseMessage(
      e,
      fallback: fallback,
      rateLimitFallback: rateLimitFallback,
      l10n: l10n,
      preParsedFieldErrors: fieldErrors,
    );
    return ParsedDioError(
      message: message,
      code: code,
      statusCode: e.response?.statusCode,
      retryAfterSeconds: retryAfterSeconds,
      fieldErrors: fieldErrors,
      shouldSuppressGlobalToast: shouldSuppressGlobalToast(e),
    );
  }

  static String parseMessage(
    DioException e, {
    String? fallback,
    String? rateLimitFallback,
    AppLocalizations? l10n,
    Map<String, List<String>>? preParsedFieldErrors,
  }) {
    // 1. Explicit connection & network errors (offline / DNS / server down)
    final errorStr = (e.error?.toString() ?? '').toLowerCase();
    final messageStr = (e.message ?? '').toLowerCase();

    final isConnectionError =
        e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        (e.type == DioExceptionType.unknown &&
            (e.error is SocketException ||
                errorStr.contains('socketexception') ||
                errorStr.contains('connection failed') ||
                errorStr.contains('network is unreachable') ||
                errorStr.contains('failed host lookup') ||
                messageStr.contains('connection failed') ||
                messageStr.contains('socketexception') ||
                messageStr.contains('the connection errored'))) ||
        e.error is SocketException ||
        e.error is HttpException ||
        e.error is HandshakeException ||
        errorStr.contains('connection failed') ||
        errorStr.contains('socketexception') ||
        errorStr.contains('network is unreachable') ||
        errorStr.contains('failed host lookup') ||
        messageStr.contains('the connection errored') ||
        messageStr.contains('connection failed') ||
        messageStr.contains('socketexception') ||
        messageStr.contains('network is unreachable');

    if (isConnectionError) {
      return l10n?.networkError ?? networkErrorMessage;
    }

    // 2. Explicit 429 Rate Limit / RATE_LIMITED backend code
    final responseDataStr = e.response?.data?.toString().toLowerCase() ?? '';
    final isRateLimited =
        e.response?.statusCode == 429 ||
        errorStr.contains('429') ||
        errorStr.contains('rate_limited') ||
        errorStr.contains('rate limit exceeded') ||
        messageStr.contains('429') ||
        messageStr.contains('rate_limited') ||
        messageStr.contains('rate limit exceeded') ||
        responseDataStr.contains('rate_limited') ||
        responseDataStr.contains('rate limit exceeded') ||
        responseDataStr.contains('rate limit') ||
        _hasRateLimitedCode(e.response?.data);

    final statusCode = e.response?.statusCode;
    final extractedMessage = _extractBackendMessage(e.response?.data);
    final fieldErrors =
        preParsedFieldErrors ?? parseFieldErrors(e.response?.data);
    final machineCode = extractErrorCode(e.response?.data);

    if (isRateLimited) {
      if (extractedMessage != null &&
          !_isGenericBackendMessage(extractedMessage)) {
        return extractedMessage;
      }
      if (rateLimitFallback != null) {
        return rateLimitFallback;
      }
      if (e.requestOptions.path.contains('/auth/login')) {
        return l10n?.loginRateLimitError ?? loginRateLimitErrorMessage;
      }
      return l10n?.rateLimitError ?? rateLimitErrorMessage;
    }

    // 3. Explicit HTTP 5xx server failures — never blame credentials or show raw Dio text
    if (statusCode != null && statusCode >= 500) {
      if (statusCode == 502 || statusCode == 503 || statusCode == 504) {
        return l10n?.serviceUnavailableError ?? serviceUnavailableErrorMessage;
      }
      if (extractedMessage != null &&
          !_isGenericBackendMessage(extractedMessage)) {
        return extractedMessage;
      }
      return l10n?.serverError ?? serverErrorMessage;
    }

    // 4. Friendly auth / permission / status mappings with EN/AR l10n fallbacks
    if (statusCode == 401 && e.requestOptions.path.contains('/auth/login')) {
      final msgLower = extractedMessage?.trim().toLowerCase();
      if (_isGenericBackendMessage(extractedMessage) ||
          msgLower == 'invalid credentials.' ||
          msgLower == 'invalid username or password.') {
        return l10n?.invalidCredentialsError ?? invalidCredentialsMessage;
      }
    }

    final isPermissionDeniedCode = _hasPermissionDeniedCode(e.response?.data);
    if (statusCode == 403 || isPermissionDeniedCode) {
      if (_isGenericBackendMessage(extractedMessage)) {
        return l10n?.forbiddenError ?? forbiddenErrorMessage;
      }
      return extractedMessage!;
    }

    if (statusCode == 401) {
      final localizedCode = _localizeMachineCode(machineCode, l10n);
      if (localizedCode != null) return localizedCode;
      if (_isGenericBackendMessage(extractedMessage)) {
        return l10n?.sessionExpiredError ?? sessionExpiredMessage;
      }
    }

    if (statusCode == 404 && _isGenericBackendMessage(extractedMessage)) {
      return l10n?.notFoundError ?? notFoundErrorMessage;
    }

    if (statusCode == 409 && _isGenericBackendMessage(extractedMessage)) {
      return l10n?.conflictError ?? conflictErrorMessage;
    }

    // 5. Validation errors (dual List + Map ASP.NET format)
    if (fieldErrors.isNotEmpty) {
      final joinedFieldErrors = fieldErrors.values
          .expand((messages) => messages)
          .toSet()
          .join('\n');
      if (joinedFieldErrors.isNotEmpty &&
          _isGenericBackendMessage(extractedMessage)) {
        return joinedFieldErrors;
      }
    }

    if ((statusCode == 400 || statusCode == 422) &&
        _isGenericBackendMessage(extractedMessage)) {
      return l10n?.badRequestError ??
          l10n?.validationErrorFallback ??
          badRequestErrorMessage;
    }

    final localizedCode = _localizeMachineCode(machineCode, l10n);
    if (localizedCode != null && _isGenericBackendMessage(extractedMessage)) {
      return localizedCode;
    }

    String errorMessage =
        fallback ?? l10n?.unexpectedError ?? 'An unexpected error occurred.';

    // 6. Server structured error response
    if (extractedMessage != null &&
        !_isGenericBackendMessage(extractedMessage)) {
      errorMessage = extractedMessage;
    } else if (e.error != null &&
        e.error is String &&
        (e.error as String).isNotEmpty &&
        !(e.error as String).toLowerCase().contains('connection failed')) {
      errorMessage = e.error as String;
    } else if (e.message != null &&
        e.message!.isNotEmpty &&
        !e.message!.contains('This exception was thrown because') &&
        !e.message!.contains('The connection errored')) {
      errorMessage = e.message!;
    }

    return errorMessage;
  }

  static String parseRawErrorMessage(String rawError, {String? fallback}) {
    final lower = rawError.toLowerCase();
    if (lower.contains('429') ||
        lower.contains('rate_limited') ||
        lower.contains('rate limit exceeded') ||
        lower.contains('rate limit')) {
      return rateLimitErrorMessage;
    }
    return rawError.isNotEmpty
        ? rawError
        : (fallback ?? 'An unexpected error occurred.');
  }
}
