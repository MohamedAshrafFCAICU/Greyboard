import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../utils/dio_error_parser.dart';

/// Single-line terminal HTTP logger that logs strictly one line per completed request
/// in debug mode, showing status, method, path/query, elapsed ms, and error messages.
class HttpLoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra['_req_time'] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      final startTime = response.requestOptions.extra['_req_time'] as int?;
      final duration = startTime != null
          ? DateTime.now().millisecondsSinceEpoch - startTime
          : 0;
      final uri = response.requestOptions.uri;
      final query = uri.query.isNotEmpty ? '?${uri.query}' : '';

      debugPrint(
        '[HTTP] ${response.statusCode} ${response.requestOptions.method} ${uri.path}$query (${duration}ms)',
      );
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      final startTime = err.requestOptions.extra['_req_time'] as int?;
      final duration = startTime != null
          ? DateTime.now().millisecondsSinceEpoch - startTime
          : 0;
      final status = err.response?.statusCode ?? 'ERR';
      final uri = err.requestOptions.uri;
      final query = uri.query.isNotEmpty ? '?${uri.query}' : '';
      final msg = DioErrorParser.parseMessage(err);

      debugPrint(
        '[HTTP] $status ${err.requestOptions.method} ${uri.path}$query (${duration}ms) -> $msg',
      );
    }

    handler.next(err);
  }
}
