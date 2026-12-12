import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Enforces HTTPS for all outgoing Dio network requests in release builds.
///
/// In debug and profile modes (`!kReleaseMode`), local HTTP endpoints (such as
/// `http://10.0.2.2:8080` or `http://localhost:8080`) remain permitted unless
/// [requireHttps] is explicitly set to `true`.
class HttpsEnforcementInterceptor extends Interceptor {
  final bool requireHttps;

  HttpsEnforcementInterceptor({this.requireHttps = kReleaseMode});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (requireHttps && options.uri.scheme.toLowerCase() != 'https') {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.badCertificate,
          error:
              'Insecure HTTP requests are blocked in release builds '
              '(uri: ${options.uri.scheme}://${options.uri.host}).',
          message:
              'Insecure HTTP requests are blocked in release builds. '
              'Configure API_BASE_URL with https://.',
        ),
      );
      return;
    }
    handler.next(options);
  }
}
