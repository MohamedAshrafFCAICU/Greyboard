import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

import '../auth/i_token_storage.dart';
import '../constants/api_constants.dart';
import '../services/optional/remote_endpoint_service.dart';
import 'admin_api_lock_interceptor.dart';
import 'auth_event_bus.dart';
import 'auth_interceptor.dart';
import 'correlation_id_interceptor.dart';
import 'http_logging_interceptor.dart';
import 'https_enforcement_interceptor.dart';
import 'optional/failover_interceptor.dart';

/// Central Dual-Dio provider.
///
/// Registers primary [dio] and dedicated, auth-free [refreshDio] to prevent
/// recursive interceptor loops during silent token rotation.
class ApiClient {
  final ITokenStorage tokenStorage;
  final AuthEventBus authEventBus;
  final String? Function()? deviceIdProvider;
  final String? Function()? devicePlatformProvider;
  final String? Function()? deviceNameProvider;
  final RemoteEndpointService? remoteEndpointService;
  final Connectivity? connectivity;

  ApiClient({
    required this.tokenStorage,
    required this.authEventBus,
    this.deviceIdProvider,
    this.devicePlatformProvider,
    this.deviceNameProvider,
    this.remoteEndpointService,
    this.connectivity,
  });

  Dio? _dio;
  Dio? _refreshDio;

  String get _effectiveBaseUrl =>
      remoteEndpointService?.activeBaseUrl ?? ApiConstants.baseUrl;

  Dio get refreshDio {
    if (_refreshDio != null) return _refreshDio!;

    _refreshDio = Dio(
      BaseOptions(
        baseUrl: _effectiveBaseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _refreshDio!.interceptors.addAll([
      HttpsEnforcementInterceptor(),
      CorrelationIdInterceptor(
        deviceIdProvider: deviceIdProvider,
        devicePlatformProvider: devicePlatformProvider,
        deviceNameProvider: deviceNameProvider,
      ),
      HttpLoggingInterceptor(),
    ]);

    return _refreshDio!;
  }

  Dio get dio {
    if (_dio != null) return _dio!;

    _dio = Dio(
      BaseOptions(
        baseUrl: _effectiveBaseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    remoteEndpointService?.bindDio(_dio!);

    _dio!.interceptors.addAll([
      HttpsEnforcementInterceptor(),
      CorrelationIdInterceptor(
        deviceIdProvider: deviceIdProvider,
        devicePlatformProvider: devicePlatformProvider,
        deviceNameProvider: deviceNameProvider,
      ),
      AdminApiLockInterceptor(tokenStorage: tokenStorage),
      HttpLoggingInterceptor(),
      AuthInterceptor(
        tokenStorage: tokenStorage,
        dio: _dio!,
        refreshDio: refreshDio,
        authEventBus: authEventBus,
        remoteEndpointService: remoteEndpointService,
      ),
      if (remoteEndpointService != null)
        FailoverInterceptor(
          remoteEndpointService: remoteEndpointService!,
          dio: _dio!,
          connectivity: connectivity,
        ),
    ]);

    return _dio!;
  }
}
