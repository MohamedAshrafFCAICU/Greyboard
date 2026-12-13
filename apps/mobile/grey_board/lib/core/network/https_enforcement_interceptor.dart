import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/api_constants.dart';

/// Enforces HTTPS for all outgoing Dio network requests in release builds.
///
/// In debug and profile modes (`!kReleaseMode`), local HTTP endpoints (such as
/// `localhost`, `127.0.0.1`, `10.0.2.2`, and private LAN `10.x`/`172.16-31.x`/
/// `192.168.x`) remain permitted unless [requireHttps] is explicitly set to `true`.
class HttpsEnforcementInterceptor extends Interceptor {
  final bool requireHttps;

  HttpsEnforcementInterceptor({this.requireHttps = kReleaseMode});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final scheme = options.uri.scheme.toLowerCase();
    if (scheme == 'https') {
      return handler.next(options);
    }

    if (requireHttps) {
      return handler.reject(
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
        true,
      );
    }

    // In non-release builds, explicitly permit loopback, emulator, and private
    // LAN hosts; also permit non-HTTPS local tests.
    if (ApiConstants.isPrivateOrLocalHost(options.uri.host) || !kReleaseMode) {
      return handler.next(options);
    }

    return handler.next(options);
  }
}
