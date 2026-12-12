import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:local_auth/local_auth.dart';

import '../auth/app_lock_cubit.dart';
import '../auth/i_token_storage.dart';
import '../constants/api_constants.dart';
import '../l10n/locale_cubit.dart';
import '../network/api_client.dart';
import '../network/auth_event_bus.dart';
import '../network/network_info.dart';
import '../network/optional/failover_interceptor.dart';
import '../network/optional/multipart_upload_helper.dart';
import '../routing/app_router.dart';
import '../services/app_lifecycle_notifier.dart';
import '../services/biometric_service.dart';
import '../services/i_notification_service.dart';
import '../services/notification_service.dart';
import '../services/optional/fcm_push_service.dart';
import '../services/optional/i_fcm_push_service.dart';
import '../services/optional/remote_endpoint_service.dart';
import '../services/session_manager.dart';
import '../services/storage_service.dart';
import '../theme/theme_cubit.dart';

final sl = GetIt.instance;

/// Initializes core singletons and active Greyboard plug-ins (B–F).
///
/// Any unused optional plug-in block below can be deleted cleanly without
/// breaking the shell because every consumer guards access with
/// `sl.isRegistered<...>()`.
Future<void> initDependencies({
  RemoteEndpointConfig remoteEndpointConfig = const RemoteEndpointConfig(),
  bool bypassHiveEncryption = false,
}) async {
  // ---------------------------------------------------------------------------
  // 1. Core Infrastructure
  // ---------------------------------------------------------------------------
  const secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
  if (!sl.isRegistered<FlutterSecureStorage>()) {
    sl.registerSingleton<FlutterSecureStorage>(secureStorage);
  }

  if (!sl.isRegistered<ITokenStorage>()) {
    sl.registerLazySingleton<ITokenStorage>(
      () => SecureTokenStorage(secureStorage: sl<FlutterSecureStorage>()),
    );
  }

  if (!sl.isRegistered<Connectivity>()) {
    sl.registerLazySingleton<Connectivity>(() => Connectivity());
  }

  if (!sl.isRegistered<AuthEventBus>()) {
    sl.registerLazySingleton<AuthEventBus>(() => AuthEventBus());
  }

  if (!sl.isRegistered<INetworkInfo>()) {
    sl.registerLazySingleton<INetworkInfo>(
      () => NetworkInfoImpl(sl<Connectivity>()),
    );
  }

  // Storage Engine (AES-256 encrypted Hive CE + corrupt-box recovery)
  final storageService = StorageService(
    secureStorage: sl<FlutterSecureStorage>(),
  );
  await storageService.initEncryption(
    sl<FlutterSecureStorage>(),
    bypassEncryptionForTest: bypassHiveEncryption,
  );
  await storageService.initGlobal();
  // User-scoped Hive boxes open strictly after authenticated sign-in via
  // SessionManager.switchUserSession(userId) (Guest Mode is disabled).
  if (!sl.isRegistered<StorageService>()) {
    sl.registerSingleton<StorageService>(storageService);
  }

  // ---------------------------------------------------------------------------
  // Optional Plug-in E: Remote Endpoint Failover
  // Delete this block + `lib/core/services/optional/remote_endpoint_service.dart`
  // & `lib/core/network/optional/failover_interceptor.dart` if not needed.
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<RemoteEndpointService>()) {
    final remoteEndpointService = RemoteEndpointService(
      secureStorage: sl<FlutterSecureStorage>(),
      config: remoteEndpointConfig,
      connectivity: sl<Connectivity>(),
    );
    await remoteEndpointService.init(awaitLocalProbe: false);
    sl.registerSingleton<RemoteEndpointService>(remoteEndpointService);
  }

  if (!sl.isRegistered<FailoverInterceptor>()) {
    sl.registerLazySingleton<FailoverInterceptor>(
      () => FailoverInterceptor(
        remoteEndpointService: sl<RemoteEndpointService>(),
        dio: sl<ApiClient>().dio,
      ),
    );
  }

  // Core HTTP Client (dual-Dio + single-flight AuthInterceptor + optional failover)
  if (!sl.isRegistered<ApiClient>()) {
    final remoteEndpointService = sl.isRegistered<RemoteEndpointService>()
        ? sl<RemoteEndpointService>()
        : null;
    final apiClient = ApiClient(
      tokenStorage: sl<ITokenStorage>(),
      authEventBus: sl<AuthEventBus>(),
      deviceIdProvider: () => sl<StorageService>().getDeviceId(),
      remoteEndpointService: remoteEndpointService,
    );
    if (remoteEndpointService != null) {
      remoteEndpointService.bindDio(apiClient.dio);
      apiClient.dio.interceptors.add(
        FailoverInterceptor(
          remoteEndpointService: remoteEndpointService,
          dio: apiClient.dio,
        ),
      );
    }
    sl.registerSingleton<ApiClient>(apiClient);
  }

  // ---------------------------------------------------------------------------
  // Optional Plug-in F: Validated Multipart Media Upload
  // Delete this block + `lib/core/network/optional/multipart_upload_helper.dart`
  // if your app does not upload media files.
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<MultipartUploadHelper>()) {
    sl.registerLazySingleton<MultipartUploadHelper>(
      () => const MultipartUploadHelper(),
    );
  }

  // ---------------------------------------------------------------------------
  // Optional Plug-in C: Local Notifications
  // Delete this block + `notification_service.dart` / `i_notification_service.dart`
  // if your app does not use OS local notifications.
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<FlutterLocalNotificationsPlugin>()) {
    sl.registerLazySingleton<FlutterLocalNotificationsPlugin>(
      () => FlutterLocalNotificationsPlugin(),
    );
  }
  if (!sl.isRegistered<INotificationService>()) {
    sl.registerLazySingleton<INotificationService>(
      () => NotificationService(
        notificationsPlugin: sl<FlutterLocalNotificationsPlugin>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Optional Plug-in D: Firebase Cloud Messaging (FCM Push)
  // Safe no-op when native Firebase config files are absent.
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<IFcmPushService>()) {
    sl.registerLazySingleton<IFcmPushService>(() => FcmPushService());
  }

  // ---------------------------------------------------------------------------
  // Optional Plug-in B: Biometric App Lock
  // Delete this block + `app_lock_cubit.dart`, `biometric_service.dart`, and
  // `biometric_lock_overlay.dart` if not needed.
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<LocalAuthentication>()) {
    sl.registerLazySingleton<LocalAuthentication>(() => LocalAuthentication());
  }
  if (!sl.isRegistered<IBiometricService>()) {
    sl.registerLazySingleton<IBiometricService>(
      () => BiometricServiceImpl(localAuth: sl<LocalAuthentication>()),
    );
  }
  if (!sl.isRegistered<AppLockCubit>()) {
    sl.registerLazySingleton<AppLockCubit>(
      () => AppLockCubit(
        biometricService: sl<IBiometricService>(),
        storageService: sl<StorageService>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Core Session, Theme, Locale, Lifecycle & Router
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<SessionManager>()) {
    sl.registerLazySingleton<SessionManager>(
      () => SessionManager(
        storageService: sl<StorageService>(),
        tokenStorage: sl<ITokenStorage>(),
        notificationService: sl.isRegistered<INotificationService>()
            ? sl<INotificationService>()
            : null,
        onRemoteLogout: (refreshToken) => sl<ApiClient>().dio.post<void>(
          ApiConstants.logout,
          data: {'refreshToken': refreshToken},
        ),
      ),
    );
  }

  if (!sl.isRegistered<ThemeCubit>()) {
    sl.registerLazySingleton<ThemeCubit>(
      () => ThemeCubit(storageService: sl<StorageService>()),
    );
  }

  if (!sl.isRegistered<LocaleCubit>()) {
    sl.registerLazySingleton<LocaleCubit>(
      () => LocaleCubit(storageService: sl<StorageService>()),
    );
  }

  if (!sl.isRegistered<AppLifecycleNotifier>()) {
    sl.registerLazySingleton<AppLifecycleNotifier>(
      () => AppLifecycleNotifier(),
    );
  }

  if (!sl.isRegistered<AppRouter>()) {
    sl.registerLazySingleton<AppRouter>(() => AppRouter());
  }

  // --- Register Feature Modules Below ---
}
