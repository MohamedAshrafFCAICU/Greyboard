import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../constants/api_constants.dart';
import '../services/device_context_service.dart';

/// Attaches `X-Correlation-ID` and Greyboard client/device identification
/// headers (`X-Greyboard-Client`, `X-Greyboard-Device-Id`,
/// `X-Greyboard-Device-Name`, plus legacy `X-Device-Id`) to every outgoing
/// HTTP request.
class CorrelationIdInterceptor extends Interceptor {
  final String? Function()? deviceIdProvider;
  final String? Function()? devicePlatformProvider;
  final String? Function()? deviceNameProvider;

  const CorrelationIdInterceptor({
    this.deviceIdProvider,
    this.devicePlatformProvider,
    this.deviceNameProvider,
  });

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!options.headers.containsKey(ApiConstants.correlationIdHeader)) {
      options.headers[ApiConstants.correlationIdHeader] = const Uuid().v4();
    }

    final deviceId = DeviceContextService.sanitizeHeaderValue(
      deviceIdProvider?.call(),
    );
    if (deviceId != null) {
      options.headers.putIfAbsent(ApiConstants.deviceIdHeader, () => deviceId);
      options.headers.putIfAbsent(
        ApiConstants.greyboardDeviceIdHeader,
        () => deviceId,
      );
    }

    final platform = DeviceContextService.sanitizeHeaderValue(
      devicePlatformProvider?.call(),
      maxLength: 64,
    );
    if (platform != null) {
      options.headers.putIfAbsent(
        ApiConstants.greyboardClientHeader,
        () => platform,
      );
    }

    final deviceName = DeviceContextService.sanitizeHeaderValue(
      deviceNameProvider?.call(),
    );
    if (deviceName != null) {
      options.headers.putIfAbsent(
        ApiConstants.greyboardDeviceNameHeader,
        () => deviceName,
      );
    }

    handler.next(options);
  }
}
