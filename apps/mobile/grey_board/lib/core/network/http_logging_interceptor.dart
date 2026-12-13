import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../utils/dio_error_parser.dart';

/// Secret-safe terminal HTTP logger emitting concise single-line logs in debug
/// mode via [debugPrintSynchronously]:
/// - `[API] POST /api/auth/login -> 200 OK (142ms)`
/// - `[API] POST /api/auth/login -> 400 Bad Request (531ms)`
/// - `[API]   ↳ Reason: Email is not confirmed... | Fields: [email]`
///
/// Strictly omits request/response bodies, cookies, `Authorization` headers,
/// attempted field values, JWTs, and verification tokens.
class HttpLoggingInterceptor extends Interceptor {
  @visibleForTesting
  static void Function(String line)? outputSink;

  @visibleForTesting
  static bool? debugModeOverride;

  static const String _startTimeExtraKey = '_api_req_start_ms';

  static const Set<String> _sensitiveQueryKeys = {
    'code',
    'token',
    'refreshtoken',
    'accesstoken',
    'idtoken',
    'password',
    'confirmpassword',
    'newpassword',
    'currentpassword',
    'secret',
    'key',
    'apikey',
    'authorization',
    'cookie',
  };

  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );
  static final RegExp _jwtPattern = RegExp(
    r'eyJ[A-Za-z0-9_-]{6,}\.[A-Za-z0-9_-]{6,}\.[A-Za-z0-9_-]{6,}',
  );
  static final RegExp _hexOrGuidPattern = RegExp(
    r'\b(?:[0-9a-fA-F]{32,}|[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})\b',
  );

  static bool get _shouldLog => debugModeOverride ?? kDebugMode;

  static void _emit(String line) {
    final sink = outputSink;
    if (sink != null) {
      sink(line);
      return;
    }
    debugPrintSynchronously(line);
  }

  static String _formatTargetPath(Uri uri) {
    final path = uri.path.isEmpty ? '/' : uri.path;
    if (uri.queryParametersAll.isEmpty) return path;

    final safePairs = <String>[];
    for (final entry in uri.queryParametersAll.entries) {
      final keyLower = entry.key.trim().toLowerCase();
      if (_sensitiveQueryKeys.contains(keyLower)) {
        safePairs.add('${entry.key}=[REDACTED]');
      } else {
        final joined = entry.value.map(_redactSensitive).join(',');
        safePairs.add('${entry.key}=$joined');
      }
    }
    return safePairs.isEmpty ? path : '$path?${safePairs.join('&')}';
  }

  static String _redactSensitive(String raw) {
    var cleaned = raw.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    cleaned = cleaned.replaceAll(_bearerPattern, 'Bearer [REDACTED]');
    cleaned = cleaned.replaceAll(_jwtPattern, '[REDACTED_JWT]');
    cleaned = cleaned.replaceAll(_hexOrGuidPattern, '[REDACTED_TOKEN]');
    if (cleaned.length > 200) {
      cleaned = '${cleaned.substring(0, 197)}...';
    }
    return cleaned;
  }

  static String _reasonPhrase(int statusCode, String? statusMessage) {
    final trimmed = statusMessage?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return trimmed;
    }
    return switch (statusCode) {
      200 => 'OK',
      201 => 'Created',
      202 => 'Accepted',
      204 => 'No Content',
      301 => 'Moved Permanently',
      302 => 'Found',
      304 => 'Not Modified',
      400 => 'Bad Request',
      401 => 'Unauthorized',
      403 => 'Forbidden',
      404 => 'Not Found',
      409 => 'Conflict',
      422 => 'Unprocessable Entity',
      429 => 'Too Many Requests',
      500 => 'Internal Server Error',
      502 => 'Bad Gateway',
      503 => 'Service Unavailable',
      504 => 'Gateway Timeout',
      _ => 'HTTP $statusCode',
    };
  }

  static String _statusGlyph(int? status) {
    if (status == null) return '❌';
    if (status >= 200 && status < 300) return '✅';
    if (status >= 300 && status < 400) return '↪️';
    return '❌';
  }

  static String _buildDiagnosticLine({
    required String reason,
    Iterable<String> fields = const [],
  }) {
    final cleanReason = _redactSensitive(reason);
    final cleanFields = fields
        .map((f) => f.trim())
        .where((f) => f.isNotEmpty)
        .toList(growable: false);
    if (cleanFields.isEmpty) {
      return '[API]   ↳ Reason: $cleanReason';
    }
    return '[API]   ↳ Reason: $cleanReason | Fields: [${cleanFields.join(', ')}]';
  }

  int _elapsedMs(RequestOptions options) {
    final start = options.extra[_startTimeExtraKey] as int?;
    if (start == null) return 0;
    final diff = DateTime.now().millisecondsSinceEpoch - start;
    return diff < 0 ? 0 : diff;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startTimeExtraKey] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (_shouldLog) {
      final elapsed = _elapsedMs(response.requestOptions);
      final method = response.requestOptions.method.toUpperCase();
      final target = _formatTargetPath(response.requestOptions.uri);
      final status = response.statusCode ?? 0;
      final glyph = _statusGlyph(status);
      final reason = _reasonPhrase(status, response.statusMessage);
      _emit('$glyph [API] $method $target -> $status $reason (${elapsed}ms)');

      if (status >= 400) {
        final syntheticError = DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
        );
        final parsed = DioErrorParser.parse(syntheticError);
        _emit(
          _buildDiagnosticLine(
            reason: parsed.message,
            fields: parsed.fieldErrors.keys,
          ),
        );
      }
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (_shouldLog) {
      final elapsed = _elapsedMs(err.requestOptions);
      final method = err.requestOptions.method.toUpperCase();
      final target = _formatTargetPath(err.requestOptions.uri);
      final status = err.response?.statusCode;
      if (status != null) {
        final glyph = _statusGlyph(status);
        final reason = _reasonPhrase(status, err.response?.statusMessage);
        _emit('$glyph [API] $method $target -> $status $reason (${elapsed}ms)');
        final parsed = DioErrorParser.parse(err);
        _emit(
          _buildDiagnosticLine(
            reason: parsed.message,
            fields: parsed.fieldErrors.keys,
          ),
        );
      } else {
        _emit(
          '❌ [API] $method $target -> ERROR ${err.type.name} (${elapsed}ms)',
        );
        final rawDetail = err.message?.trim();
        final reasonText = (rawDetail != null && rawDetail.isNotEmpty)
            ? '${err.type.name} ($rawDetail)'
            : err.type.name;
        _emit(_buildDiagnosticLine(reason: reasonText));
      }
    }
    handler.next(err);
  }
}
