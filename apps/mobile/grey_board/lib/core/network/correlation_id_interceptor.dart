import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../constants/api_constants.dart';

/// Attaches an `X-Correlation-ID` and optional `X-Device-Id` header to every
/// outgoing HTTP request for end-to-end client/server log correlation.
class CorrelationIdInterceptor extends Interceptor {
  final String? Function()? deviceIdProvider;

  const CorrelationIdInterceptor({this.deviceIdProvider});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!options.headers.containsKey(ApiConstants.correlationIdHeader)) {
      options.headers[ApiConstants.correlationIdHeader] = const Uuid().v4();
    }
    if (!options.headers.containsKey(ApiConstants.deviceIdHeader)) {
      final deviceId = deviceIdProvider?.call();
      if (deviceId != null && deviceId.trim().isNotEmpty) {
        options.headers[ApiConstants.deviceIdHeader] = deviceId;
      }
    }
    handler.next(options);
  }
}
