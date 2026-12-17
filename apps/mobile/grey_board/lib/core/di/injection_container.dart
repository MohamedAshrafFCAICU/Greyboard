import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart' show NetworkImage;

import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/datasources/social_auth_provider_impl.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/i_auth_repository.dart';
import '../../features/auth/domain/repositories/i_social_auth_provider.dart';
import '../../features/auth/domain/usecases/complete_profile_usecase.dart';
import '../../features/auth/domain/usecases/confirm_email_usecase.dart';
import '../../features/auth/domain/usecases/external_login_usecase.dart';
import '../../features/auth/domain/usecases/forgot_password_usecase.dart';
import '../../features/auth/domain/usecases/get_profile_usecase.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/domain/usecases/register_usecase.dart';
import '../../features/auth/domain/usecases/resend_confirmation_email_usecase.dart';
import '../../features/auth/domain/usecases/reset_password_usecase.dart';
import '../../features/auth/domain/usecases/restore_local_session_usecase.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_session_controller.dart';
import '../../features/calendar/data/datasources/calendar_local_data_source.dart';
import '../../features/calendar/data/datasources/calendar_remote_data_source.dart';
import '../../features/calendar/data/repositories/calendar_repository_impl.dart';
import '../../features/calendar/domain/repositories/i_calendar_repository.dart';
import '../../features/calendar/domain/usecases/create_personal_event_usecase.dart';
import '../../features/calendar/domain/usecases/delete_personal_event_usecase.dart';
import '../../features/calendar/domain/usecases/get_aggregated_calendar_usecase.dart';
import '../../features/calendar/domain/usecases/update_personal_event_usecase.dart';
import '../../features/calendar/presentation/bloc/calendar_bloc.dart';
import '../../features/courses/data/datasources/announcement_local_data_source.dart';
import '../../features/courses/data/datasources/announcement_remote_data_source.dart';
import '../../features/courses/data/datasources/course_assignments_local_data_source.dart';
import '../../features/courses/data/datasources/course_assignments_remote_data_source.dart';
import '../../features/courses/data/datasources/course_attendance_local_data_source.dart';
import '../../features/courses/data/datasources/course_attendance_remote_data_source.dart';
import '../../features/courses/data/datasources/course_calendar_local_data_source.dart';
import '../../features/courses/data/datasources/course_calendar_remote_data_source.dart';
import '../../features/courses/data/datasources/course_content_local_data_source.dart';
import '../../features/courses/data/datasources/course_content_remote_data_source.dart';
import '../../features/courses/data/datasources/course_grades_local_data_source.dart';
import '../../features/courses/data/datasources/course_grades_remote_data_source.dart';
import '../../features/courses/data/datasources/course_live_sessions_local_data_source.dart';
import '../../features/courses/data/datasources/course_live_sessions_remote_data_source.dart';
import '../../features/courses/data/datasources/course_local_data_source.dart';
import '../../features/courses/data/datasources/course_people_local_data_source.dart';
import '../../features/courses/data/datasources/course_people_remote_data_source.dart';
import '../../features/courses/data/datasources/course_quizzes_local_data_source.dart';
import '../../features/courses/data/datasources/course_quizzes_remote_data_source.dart';
import '../../features/courses/data/datasources/course_remote_data_source.dart';
import '../../features/courses/data/repositories/announcement_repository_impl.dart';
import '../../features/courses/data/repositories/course_assignments_repository_impl.dart';
import '../../features/courses/data/repositories/course_attendance_repository_impl.dart';
import '../../features/courses/data/repositories/course_calendar_repository_impl.dart';
import '../../features/courses/data/repositories/course_content_repository_impl.dart';
import '../../features/courses/data/repositories/course_grades_repository_impl.dart';
import '../../features/courses/data/repositories/course_live_sessions_repository_impl.dart';
import '../../features/courses/data/repositories/course_offline_vault_repository_impl.dart';
import '../../features/courses/data/repositories/course_people_repository_impl.dart';
import '../../features/courses/data/repositories/course_quizzes_repository_impl.dart';
import '../../features/courses/data/repositories/course_repository_impl.dart';
import '../../features/courses/domain/repositories/i_announcement_repository.dart';
import '../../features/courses/domain/repositories/i_course_assignments_repository.dart';
import '../../features/courses/domain/repositories/i_course_attendance_repository.dart';
import '../../features/courses/domain/repositories/i_course_calendar_repository.dart';
import '../../features/courses/domain/repositories/i_course_content_repository.dart';
import '../../features/courses/domain/repositories/i_course_grades_repository.dart';
import '../../features/courses/domain/repositories/i_course_live_sessions_repository.dart';
import '../../features/courses/domain/repositories/i_course_offline_vault_repository.dart';
import '../../features/courses/domain/repositories/i_course_people_repository.dart';
import '../../features/courses/domain/repositories/i_course_quizzes_repository.dart';
import '../../features/courses/domain/repositories/i_course_repository.dart';
import '../../features/courses/domain/usecases/add_announcement_comment_usecase.dart';
import '../../features/courses/domain/usecases/add_student_attendance_usecase.dart';
import '../../features/courses/domain/usecases/archive_course_usecase.dart';
import '../../features/courses/domain/usecases/assign_student_grade_usecase.dart';
import '../../features/courses/domain/usecases/course_live_sessions_usecases.dart';
import '../../features/courses/domain/usecases/create_announcement_usecase.dart';
import '../../features/courses/domain/usecases/create_assignment_usecase.dart';
import '../../features/courses/domain/usecases/create_course_calendar_event_usecase.dart';
import '../../features/courses/domain/usecases/create_course_usecase.dart';
import '../../features/courses/domain/usecases/create_material_module_usecase.dart';
import '../../features/courses/domain/usecases/create_quiz_usecase.dart';
import '../../features/courses/domain/usecases/delete_announcement_comment_usecase.dart';
import '../../features/courses/domain/usecases/delete_announcement_usecase.dart';
import '../../features/courses/domain/usecases/delete_assignment_usecase.dart';
import '../../features/courses/domain/usecases/delete_attendance_topic_usecase.dart';
import '../../features/courses/domain/usecases/delete_course_calendar_event_usecase.dart';
import '../../features/courses/domain/usecases/delete_course_material_usecase.dart';
import '../../features/courses/domain/usecases/delete_course_usecase.dart';
import '../../features/courses/domain/usecases/delete_material_module_usecase.dart';
import '../../features/courses/domain/usecases/delete_my_submission_usecase.dart';
import '../../features/courses/domain/usecases/delete_quiz_usecase.dart';
import '../../features/courses/domain/usecases/download_gradebook_usecase.dart';
import '../../features/courses/domain/usecases/generate_attendance_qr_usecase.dart';
import '../../features/courses/domain/usecases/get_announcement_comments_usecase.dart';
import '../../features/courses/domain/usecases/get_announcement_detail_usecase.dart';
import '../../features/courses/domain/usecases/get_announcements_usecase.dart';
import '../../features/courses/domain/usecases/get_archived_courses_usecase.dart';
import '../../features/courses/domain/usecases/get_assignment_detail_usecase.dart';
import '../../features/courses/domain/usecases/get_assignment_submissions_usecase.dart';
import '../../features/courses/domain/usecases/get_course_assignments_usecase.dart';
import '../../features/courses/domain/usecases/get_course_attendance_usecase.dart';
import '../../features/courses/domain/usecases/get_course_calendar_events_usecase.dart';
import '../../features/courses/domain/usecases/get_course_content_usecase.dart';
import '../../features/courses/domain/usecases/get_course_detail_usecase.dart';
import '../../features/courses/domain/usecases/get_course_gradebook_usecase.dart';
import '../../features/courses/domain/usecases/get_course_people_usecase.dart';
import '../../features/courses/domain/usecases/get_course_quizzes_usecase.dart';
import '../../features/courses/domain/usecases/get_enrolled_courses_usecase.dart';
import '../../features/courses/domain/usecases/get_instructor_submission_detail_usecase.dart';
import '../../features/courses/domain/usecases/get_my_assignment_submission_usecase.dart';
import '../../features/courses/domain/usecases/get_plagiarism_report_usecase.dart';
import '../../features/courses/domain/usecases/get_public_courses_usecase.dart';
import '../../features/courses/domain/usecases/get_quiz_detail_usecase.dart';
import '../../features/courses/domain/usecases/grade_assignment_submission_usecase.dart';
import '../../features/courses/domain/usecases/import_external_grades_usecase.dart';
import '../../features/courses/domain/usecases/join_course_usecase.dart';
import '../../features/courses/domain/usecases/leave_course_usecase.dart';
import '../../features/courses/domain/usecases/manage_enrollment_usecase.dart';
import '../../features/courses/domain/usecases/publish_assignment_grades_usecase.dart';
import '../../features/courses/domain/usecases/quiz_submissions_usecases.dart';
import '../../features/courses/domain/usecases/update_plagiarism_status_usecase.dart';
import '../../features/courses/domain/usecases/publish_attendance_grades_usecase.dart';
import '../../features/courses/domain/usecases/purge_course_cache_usecase.dart';
import '../../features/courses/domain/usecases/remove_attendance_scan_usecase.dart';
import '../../features/courses/domain/usecases/reorder_course_materials_usecase.dart';
import '../../features/courses/domain/usecases/reorder_grade_items_usecase.dart';
import '../../features/courses/domain/usecases/reorder_material_modules_usecase.dart';
import '../../features/courses/domain/usecases/reset_student_device_usecase.dart';
import '../../features/courses/domain/usecases/respond_to_enrollment_usecase.dart';
import '../../features/courses/domain/usecases/respond_to_enrollments_bulk_usecase.dart';
import '../../features/courses/domain/usecases/scan_attendance_code_usecase.dart';
import '../../features/courses/domain/usecases/submit_assignment_usecase.dart';
import '../../features/courses/domain/usecases/submit_quiz_usecase.dart';
import '../../features/courses/domain/usecases/toggle_pin_announcement_comment_usecase.dart';
import '../../features/courses/domain/usecases/unarchive_course_usecase.dart';
import '../../features/courses/domain/usecases/update_announcement_comment_usecase.dart';
import '../../features/courses/domain/usecases/update_announcement_usecase.dart';
import '../../features/courses/domain/usecases/update_assignment_usecase.dart';
import '../../features/courses/domain/usecases/update_course_calendar_event_usecase.dart';
import '../../features/courses/domain/usecases/update_course_material_restrictions_usecase.dart';
import '../../features/courses/domain/usecases/update_course_usecase.dart';
import '../../features/courses/domain/usecases/update_grade_item_total_points_usecase.dart';
import '../../features/courses/domain/usecases/update_material_module_usecase.dart';
import '../../features/courses/domain/usecases/update_quiz_usecase.dart';
import '../../features/courses/domain/usecases/upload_course_material_usecase.dart';
import '../../features/courses/presentation/bloc/announcement_comments_cubit.dart';
import '../../features/courses/presentation/bloc/announcements_bloc.dart';
import '../../features/courses/presentation/bloc/archived_courses_bloc.dart';
import '../../features/courses/presentation/bloc/assignment_submissions_bloc.dart';
import '../../features/courses/presentation/bloc/classwork_bloc.dart';
import '../../features/courses/presentation/bloc/course_attendance_bloc.dart';
import '../../features/courses/presentation/bloc/course_calendar_bloc.dart';
import '../../features/courses/presentation/bloc/course_content_bloc.dart';
import '../../features/courses/presentation/bloc/course_grades_bloc.dart';
import '../../features/courses/presentation/bloc/course_live_sessions_bloc.dart';
import '../../features/courses/presentation/bloc/course_offline_vault_cubit.dart';
import '../../features/courses/presentation/bloc/course_people_bloc.dart';
import '../../features/courses/presentation/bloc/course_quizzes_bloc.dart';
import '../../features/courses/presentation/bloc/course_settings_cubit.dart';
import '../../features/courses/presentation/bloc/course_workspace_bloc.dart';
import '../../features/courses/presentation/bloc/courses_bloc.dart';
import '../../features/courses/presentation/bloc/create_course_cubit.dart';
import '../../features/courses/presentation/bloc/join_course_bloc.dart';
import '../../features/courses/presentation/bloc/live_session_room_bloc.dart';
import '../../features/courses/presentation/bloc/quiz_submissions_bloc.dart';
import '../../features/courses/presentation/bloc/quiz_take_bloc.dart';
import '../../features/courses/presentation/bloc/remove_course_cubit.dart';
import '../../features/courses/presentation/utils/jitsi_room_controller.dart';
import '../../features/courses/presentation/utils/quiz_proctoring_recorder.dart';
import '../../features/notifications/data/datasources/notifications_local_data_source.dart';
import '../../features/notifications/data/datasources/notifications_remote_data_source.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/notifications/domain/repositories/i_notifications_repository.dart';
import '../../features/notifications/domain/usecases/get_notifications_usecase.dart';
import '../../features/notifications/domain/usecases/mark_all_notifications_read_usecase.dart';
import '../../features/notifications/domain/usecases/mark_notification_read_usecase.dart';
import '../../features/notifications/presentation/bloc/notifications_bloc.dart';
import '../../features/profile/data/datasources/profile_local_data_source.dart';
import '../../features/profile/data/datasources/profile_remote_data_source.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/i_profile_repository.dart';
import '../../features/profile/domain/usecases/change_email_usecase.dart';
import '../../features/profile/domain/usecases/change_password_usecase.dart';
import '../../features/profile/domain/usecases/delete_profile_picture_usecase.dart';
import '../../features/profile/domain/usecases/get_cached_profile_usecase.dart';
import '../../features/profile/domain/usecases/get_user_profile_usecase.dart';
import '../../features/profile/domain/usecases/update_profile_usecase.dart';
import '../../features/profile/domain/usecases/upload_profile_picture_usecase.dart';
import '../../features/profile/presentation/bloc/account_security_cubit.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';
import '../auth/app_lock_cubit.dart';
import '../auth/i_session_controller.dart';
import '../auth/i_token_storage.dart';
import '../auth/profile_session_sync_bus.dart';
import '../constants/api_constants.dart';
import '../constants/storage_keys.dart';
import '../l10n/locale_cubit.dart';
import '../network/api_client.dart';
import '../network/auth_event_bus.dart';
import '../network/auth_interceptor.dart';
import '../network/network_info.dart';
import '../network/optional/multipart_upload_helper.dart';
import '../routing/app_router.dart';
import '../services/app_lifecycle_notifier.dart';
import '../services/biometric_service.dart';
import '../services/course_cache_security_purger.dart';
import '../services/deep_link_service.dart';
import '../services/device_context_service.dart';
import '../services/encrypted_course_vault_service.dart';
import '../services/i_notification_service.dart';
import '../services/live_media_permissions_service.dart';
import '../services/notification_service.dart';
import '../services/notifications_refresh_bus.dart';
import '../services/offline_vault_reader.dart';
import '../services/optional/fcm_push_coordinator.dart';
import '../services/optional/fcm_push_service.dart';
import '../services/optional/i_fcm_push_service.dart';
import '../services/optional/remote_endpoint_service.dart';
import '../services/secure_attachment_service.dart';
import '../services/secure_media_preview_service.dart';
import '../services/session_manager.dart';
import '../services/storage_service.dart';
import '../services/window_security_service.dart';
import '../theme/theme_cubit.dart';
import '../utils/media_url_resolver.dart';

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

  if (!sl.isRegistered<ProfileSessionSyncBus>()) {
    sl.registerLazySingleton<ProfileSessionSyncBus>(
      () => ProfileSessionSyncBus(),
    );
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
  storageService.registerUserBox(StorageKeys.profileBox);
  storageService.registerUserBox(StorageKeys.coursesBox);
  storageService.registerUserBox(StorageKeys.archivedCoursesBox);
  storageService.registerUserBox(StorageKeys.courseDetailsBox);
  storageService.registerUserBox(StorageKeys.announcementsBox);
  storageService.registerUserBox(StorageKeys.announcementCommentsBox);
  storageService.registerUserBox(StorageKeys.courseContentBox);
  storageService.registerUserBox(StorageKeys.coursePeopleBox);
  storageService.registerUserBox(StorageKeys.courseAttendanceBox);
  storageService.registerUserBox(StorageKeys.courseCalendarBox);
  storageService.registerUserBox(StorageKeys.courseGradesBox);
  storageService.registerUserBox(StorageKeys.assignmentsBox);
  storageService.registerUserBox(StorageKeys.quizzesBox);
  storageService.registerUserBox(StorageKeys.liveSessionsBox);
  storageService.registerUserBox(StorageKeys.personalCalendarBox);
  storageService.registerUserBox(StorageKeys.notificationsBox);
  storageService.registerUserBox(StorageKeys.pdfReaderStateBox);
  storageService.registerUserBox(StorageKeys.mediaPlayerStateBox);
  storageService.registerUserBox(StorageKeys.offlineVaultIndexBox);
  // User-scoped Hive boxes open strictly after authenticated sign-in via
  // SessionManager.switchUserSession(userId) (Guest Mode is disabled).
  if (!sl.isRegistered<StorageService>()) {
    sl.registerSingleton<StorageService>(storageService);
  }

  if (!sl.isRegistered<DeviceContextService>()) {
    final deviceContextService = DeviceContextService(
      storageService: sl<StorageService>(),
    );
    await deviceContextService.init();
    sl.registerSingleton<DeviceContextService>(deviceContextService);
  }

  // ---------------------------------------------------------------------------
  // Optional Plug-in E: Remote Endpoint Failover
  // Delete this block + `lib/core/services/optional/remote_endpoint_service.dart`
  // & `lib/core/network/optional/failover_interceptor.dart` if not needed.
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<RemoteEndpointService>()) {
    final hasExplicitRemoteBaseUrl =
        !kReleaseMode &&
        remoteEndpointConfig.bootstrapConfigUrl == null &&
        remoteEndpointConfig.localBaseUrl == null &&
        ApiConstants.hasConfiguredBaseUrl &&
        !ApiConstants.isLocalUrl(ApiConstants.baseUrl);
    final effectiveConfig = hasExplicitRemoteBaseUrl
        ? RemoteEndpointConfig(defaultProductionBaseUrl: ApiConstants.baseUrl)
        : remoteEndpointConfig;
    final remoteEndpointService = RemoteEndpointService(
      secureStorage: sl<FlutterSecureStorage>(),
      config: effectiveConfig,
      connectivity: sl<Connectivity>(),
      enableLocalProbe: hasExplicitRemoteBaseUrl ? false : null,
    );
    await remoteEndpointService.init(awaitLocalProbe: false);
    sl.registerSingleton<RemoteEndpointService>(remoteEndpointService);
  }

  if (!sl.isRegistered<MediaUrlResolver>()) {
    sl.registerLazySingleton<MediaUrlResolver>(
      () => MediaUrlResolver(
        remoteEndpointService: sl.isRegistered<RemoteEndpointService>()
            ? sl<RemoteEndpointService>()
            : null,
      ),
    );
  }

  // Core HTTP Client (dual-Dio + single-flight AuthInterceptor + single FailoverInterceptor)
  if (!sl.isRegistered<ApiClient>()) {
    final remoteEndpointService = sl.isRegistered<RemoteEndpointService>()
        ? sl<RemoteEndpointService>()
        : null;
    final deviceContextService = sl<DeviceContextService>();
    final apiClient = ApiClient(
      tokenStorage: sl<ITokenStorage>(),
      authEventBus: sl<AuthEventBus>(),
      deviceIdProvider: () => deviceContextService.deviceId,
      devicePlatformProvider: () => deviceContextService.clientPlatform,
      deviceNameProvider: () => deviceContextService.deviceName,
      remoteEndpointService: remoteEndpointService,
      connectivity: sl<Connectivity>(),
    );
    remoteEndpointService?.bindDio(apiClient.dio);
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
        storageService: sl<StorageService>(),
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
  if (!sl.isRegistered<WindowSecurityService>()) {
    sl.registerLazySingleton<WindowSecurityService>(
      () => WindowSecurityService(),
    );
  }

  if (!sl.isRegistered<LiveMediaPermissionsService>()) {
    sl.registerLazySingleton<LiveMediaPermissionsService>(
      () => LiveMediaPermissionsService(),
    );
  }

  if (!sl.isRegistered<SessionManager>()) {
    sl.registerLazySingleton<SessionManager>(
      () => SessionManager(
        storageService: sl<StorageService>(),
        tokenStorage: sl<ITokenStorage>(),
        secureStorage: sl<FlutterSecureStorage>(),
        notificationService: sl.isRegistered<INotificationService>()
            ? sl<INotificationService>()
            : null,
        windowSecurityService: sl<WindowSecurityService>(),
        onBeforeRemoteLogout: () => sl.isRegistered<FcmPushCoordinator>()
            ? sl<FcmPushCoordinator>().unregisterCurrentToken()
            : Future<void>.value(),
        onRemoteLogout: (refreshToken) => sl<ApiClient>().dio.post<void>(
          ApiConstants.logout,
          data: {'refreshToken': refreshToken},
          options: Options(
            sendTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 4),
            extra: const {AuthInterceptor.skipAuthRefreshExtraKey: true},
          ),
        ),
      ),
    );
  }

  if (!sl.isRegistered<CourseCacheSecurityPurger>()) {
    sl.registerLazySingleton<CourseCacheSecurityPurger>(
      () => CourseCacheSecurityPurger(storageService: sl<StorageService>()),
    );
  }

  if (!sl.isRegistered<EncryptedCourseVaultService>()) {
    sl.registerLazySingleton<EncryptedCourseVaultService>(
      () => EncryptedCourseVaultService(
        apiClient: sl<ApiClient>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
        secureStorage: sl<FlutterSecureStorage>(),
      ),
    );
  }
  if (!sl.isRegistered<IOfflineVaultReader>()) {
    sl.registerLazySingleton<IOfflineVaultReader>(
      () => sl<EncryptedCourseVaultService>(),
    );
  }

  if (!sl.isRegistered<SecureAttachmentService>()) {
    sl.registerLazySingleton<SecureAttachmentService>(
      () => SecureAttachmentService(
        apiClient: sl<ApiClient>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
        vaultReader: sl<IOfflineVaultReader>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<SecureAttachmentService>().clearAll(),
    );
  }

  if (!sl.isRegistered<SecureMediaPreviewService>()) {
    sl.registerLazySingleton<SecureMediaPreviewService>(
      () => SecureMediaPreviewService(
        apiClient: sl<ApiClient>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
        vaultReader: sl<IOfflineVaultReader>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<SecureMediaPreviewService>().clearSession(),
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

  if (!sl.isRegistered<NotificationsRefreshBus>()) {
    sl.registerLazySingleton<NotificationsRefreshBus>(
      () => NotificationsRefreshBus(),
    );
  }

  if (!sl.isRegistered<AppLifecycleNotifier>()) {
    sl.registerLazySingleton<AppLifecycleNotifier>(
      () => AppLifecycleNotifier(
        onResumed: () {
          if (!sl.isRegistered<AuthBloc>() ||
              !sl.isRegistered<NotificationsRefreshBus>()) {
            return;
          }
          final authState = sl<AuthBloc>().state;
          if (authState.isAuthenticated && !authState.isAdmin) {
            sl<NotificationsRefreshBus>().requestRefresh(
              minInterval: const Duration(seconds: 30),
            );
          }
        },
      ),
    );
  }

  if (!sl.isRegistered<AppRouter>()) {
    sl.registerLazySingleton<AppRouter>(() => AppRouter());
  }

  if (!sl.isRegistered<DeepLinkService>()) {
    sl.registerLazySingleton<DeepLinkService>(
      () => DeepLinkService(onNavigate: AppRouter.navigateFromDeepLink),
    );
  }

  if (!sl.isRegistered<FcmPushCoordinator>()) {
    sl.registerLazySingleton<FcmPushCoordinator>(
      () => FcmPushCoordinator(
        fcmPushService: sl<IFcmPushService>(),
        notificationService: sl.isRegistered<INotificationService>()
            ? sl<INotificationService>()
            : null,
        storageService: sl<StorageService>(),
        apiClient: sl<ApiClient>(),
        notificationsRefreshBus: sl<NotificationsRefreshBus>(),
        onNavigate: AppRouter.navigateFromNotificationRoute,
        isAuthenticatedProvider: () =>
            sl.isRegistered<AuthBloc>() && sl<AuthBloc>().state.isAuthenticated,
        isAdminProvider: () =>
            sl.isRegistered<AuthBloc>() && sl<AuthBloc>().state.isAdmin,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Feature: Authentication & Dual Role Shells
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ISocialAuthProvider>()) {
    sl.registerLazySingleton<ISocialAuthProvider>(
      () => SocialAuthProviderImpl(),
    );
  }
  if (!sl.isRegistered<IAuthRemoteDataSource>()) {
    sl.registerLazySingleton<IAuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<IAuthRepository>()) {
    sl.registerLazySingleton<IAuthRepository>(
      () => AuthRepositoryImpl(
        remoteDataSource: sl<IAuthRemoteDataSource>(),
        socialAuthProvider: sl<ISocialAuthProvider>(),
        tokenStorage: sl<ITokenStorage>(),
        sessionManager: sl<SessionManager>(),
        authEventBus: sl<AuthEventBus>(),
      ),
    );
  }
  if (!sl.isRegistered<RestoreLocalSessionUseCase>()) {
    sl.registerLazySingleton<RestoreLocalSessionUseCase>(
      () => RestoreLocalSessionUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<LoginUseCase>()) {
    sl.registerLazySingleton<LoginUseCase>(
      () => LoginUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<ExternalLoginUseCase>()) {
    sl.registerLazySingleton<ExternalLoginUseCase>(
      () => ExternalLoginUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<RegisterUseCase>()) {
    sl.registerLazySingleton<RegisterUseCase>(
      () => RegisterUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<ConfirmEmailUseCase>()) {
    sl.registerLazySingleton<ConfirmEmailUseCase>(
      () => ConfirmEmailUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<ResendConfirmationEmailUseCase>()) {
    sl.registerLazySingleton<ResendConfirmationEmailUseCase>(
      () => ResendConfirmationEmailUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<ForgotPasswordUseCase>()) {
    sl.registerLazySingleton<ForgotPasswordUseCase>(
      () => ForgotPasswordUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<ResetPasswordUseCase>()) {
    sl.registerLazySingleton<ResetPasswordUseCase>(
      () => ResetPasswordUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<GetProfileUseCase>()) {
    sl.registerLazySingleton<GetProfileUseCase>(
      () => GetProfileUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<CompleteProfileUseCase>()) {
    sl.registerLazySingleton<CompleteProfileUseCase>(
      () => CompleteProfileUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<LogoutUseCase>()) {
    sl.registerLazySingleton<LogoutUseCase>(
      () => LogoutUseCase(sl<IAuthRepository>()),
    );
  }
  if (!sl.isRegistered<AuthBloc>()) {
    sl.registerLazySingleton<AuthBloc>(
      () => AuthBloc(
        restoreLocalSessionUseCase: sl<RestoreLocalSessionUseCase>(),
        loginUseCase: sl<LoginUseCase>(),
        externalLoginUseCase: sl<ExternalLoginUseCase>(),
        registerUseCase: sl<RegisterUseCase>(),
        confirmEmailUseCase: sl<ConfirmEmailUseCase>(),
        resendConfirmationEmailUseCase: sl<ResendConfirmationEmailUseCase>(),
        forgotPasswordUseCase: sl<ForgotPasswordUseCase>(),
        resetPasswordUseCase: sl<ResetPasswordUseCase>(),
        getProfileUseCase: sl<GetProfileUseCase>(),
        completeProfileUseCase: sl<CompleteProfileUseCase>(),
        logoutUseCase: sl<LogoutUseCase>(),
        authEventBus: sl<AuthEventBus>(),
        profileSessionSyncBus: sl<ProfileSessionSyncBus>(),
      ),
    );
  }
  if (!sl.isRegistered<ISessionController>()) {
    sl.registerLazySingleton<ISessionController>(
      () => AuthSessionController(sl<AuthBloc>()),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Feature: User Profile, Avatar & Account Security
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<IProfileLocalDataSource>()) {
    sl.registerLazySingleton<IProfileLocalDataSource>(
      () => ProfileLocalDataSourceImpl(storageService: sl<StorageService>()),
    );
  }
  if (!sl.isRegistered<IProfileRemoteDataSource>()) {
    sl.registerLazySingleton<IProfileRemoteDataSource>(
      () => ProfileRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<IProfileRepository>()) {
    sl.registerLazySingleton<IProfileRepository>(
      () => ProfileRepositoryImpl(
        localDataSource: sl<IProfileLocalDataSource>(),
        remoteDataSource: sl<IProfileRemoteDataSource>(),
        storageService: sl<StorageService>(),
        tokenStorage: sl<ITokenStorage>(),
        profileSessionSyncBus: sl<ProfileSessionSyncBus>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<IProfileRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCachedProfileUseCase>()) {
    sl.registerLazySingleton<GetCachedProfileUseCase>(
      () => GetCachedProfileUseCase(sl<IProfileRepository>()),
    );
  }
  if (!sl.isRegistered<GetUserProfileUseCase>()) {
    sl.registerLazySingleton<GetUserProfileUseCase>(
      () => GetUserProfileUseCase(sl<IProfileRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateProfileUseCase>()) {
    sl.registerLazySingleton<UpdateProfileUseCase>(
      () => UpdateProfileUseCase(sl<IProfileRepository>()),
    );
  }
  if (!sl.isRegistered<UploadProfilePictureUseCase>()) {
    sl.registerLazySingleton<UploadProfilePictureUseCase>(
      () => UploadProfilePictureUseCase(sl<IProfileRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteProfilePictureUseCase>()) {
    sl.registerLazySingleton<DeleteProfilePictureUseCase>(
      () => DeleteProfilePictureUseCase(sl<IProfileRepository>()),
    );
  }
  if (!sl.isRegistered<ChangeEmailUseCase>()) {
    sl.registerLazySingleton<ChangeEmailUseCase>(
      () => ChangeEmailUseCase(sl<IProfileRepository>()),
    );
  }
  if (!sl.isRegistered<ChangePasswordUseCase>()) {
    sl.registerLazySingleton<ChangePasswordUseCase>(
      () => ChangePasswordUseCase(sl<IProfileRepository>()),
    );
  }
  if (!sl.isRegistered<ProfileBloc>()) {
    sl.registerFactory<ProfileBloc>(
      () => ProfileBloc(
        repository: sl<IProfileRepository>(),
        getUserProfileUseCase: sl<GetUserProfileUseCase>(),
        updateProfileUseCase: sl<UpdateProfileUseCase>(),
        uploadProfilePictureUseCase: sl<UploadProfilePictureUseCase>(),
        deleteProfilePictureUseCase: sl<DeleteProfilePictureUseCase>(),
        profileSessionSyncBus: sl<ProfileSessionSyncBus>(),
        mediaUrlResolver: sl<MediaUrlResolver>(),
        evictImageUrl: (resolvedUrl) async {
          try {
            await NetworkImage(resolvedUrl).evict();
          } catch (_) {}
        },
      ),
    );
  }
  if (!sl.isRegistered<AccountSecurityCubit>()) {
    sl.registerFactory<AccountSecurityCubit>(
      () => AccountSecurityCubit(
        changeEmailUseCase: sl<ChangeEmailUseCase>(),
        changePasswordUseCase: sl<ChangePasswordUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Feature: Courses (Active, Archived, Create, Join & Tier-3 Lock)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseLocalDataSource>()) {
    sl.registerLazySingleton<ICourseLocalDataSource>(
      () => CourseLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICourseRemoteDataSource>()) {
    sl.registerLazySingleton<ICourseRemoteDataSource>(
      () => CourseRemoteDataSourceImpl(
        apiClient: sl<ApiClient>(),
        deviceContextService: sl.isRegistered<DeviceContextService>()
            ? sl<DeviceContextService>()
            : null,
      ),
    );
  }
  if (!sl.isRegistered<ICourseRepository>()) {
    sl.registerLazySingleton<ICourseRepository>(
      () => CourseRepositoryImpl(
        localDataSource: sl<ICourseLocalDataSource>(),
        remoteDataSource: sl<ICourseRemoteDataSource>(),
        storageService: sl<StorageService>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICourseRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetEnrolledCoursesUseCase>()) {
    sl.registerLazySingleton<GetEnrolledCoursesUseCase>(
      () => GetEnrolledCoursesUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<GetArchivedCoursesUseCase>()) {
    sl.registerLazySingleton<GetArchivedCoursesUseCase>(
      () => GetArchivedCoursesUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<GetPublicCoursesUseCase>()) {
    sl.registerLazySingleton<GetPublicCoursesUseCase>(
      () => GetPublicCoursesUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<CreateCourseUseCase>()) {
    sl.registerLazySingleton<CreateCourseUseCase>(
      () => CreateCourseUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<JoinCourseUseCase>()) {
    sl.registerLazySingleton<JoinCourseUseCase>(
      () => JoinCourseUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<PurgeCourseCacheUseCase>()) {
    sl.registerLazySingleton<PurgeCourseCacheUseCase>(
      () => PurgeCourseCacheUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<GetCourseDetailUseCase>()) {
    sl.registerLazySingleton<GetCourseDetailUseCase>(
      () => GetCourseDetailUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateCourseUseCase>()) {
    sl.registerLazySingleton<UpdateCourseUseCase>(
      () => UpdateCourseUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<ArchiveCourseUseCase>()) {
    sl.registerLazySingleton<ArchiveCourseUseCase>(
      () => ArchiveCourseUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<UnarchiveCourseUseCase>()) {
    sl.registerLazySingleton<UnarchiveCourseUseCase>(
      () => UnarchiveCourseUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<LeaveCourseUseCase>()) {
    sl.registerLazySingleton<LeaveCourseUseCase>(
      () => LeaveCourseUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteCourseUseCase>()) {
    sl.registerLazySingleton<DeleteCourseUseCase>(
      () => DeleteCourseUseCase(sl<ICourseRepository>()),
    );
  }
  if (!sl.isRegistered<CoursesBloc>()) {
    sl.registerFactory<CoursesBloc>(
      () => CoursesBloc(
        repository: sl<ICourseRepository>(),
        getEnrolledCoursesUseCase: sl<GetEnrolledCoursesUseCase>(),
      ),
    );
  }
  if (!sl.isRegistered<ArchivedCoursesBloc>()) {
    sl.registerFactory<ArchivedCoursesBloc>(
      () => ArchivedCoursesBloc(
        repository: sl<ICourseRepository>(),
        getArchivedCoursesUseCase: sl<GetArchivedCoursesUseCase>(),
        unarchiveCourseUseCase: sl<UnarchiveCourseUseCase>(),
      ),
    );
  }
  if (!sl.isRegistered<CreateCourseCubit>()) {
    sl.registerFactory<CreateCourseCubit>(
      () => CreateCourseCubit(createCourseUseCase: sl<CreateCourseUseCase>()),
    );
  }
  if (!sl.isRegistered<JoinCourseBloc>()) {
    sl.registerFactory<JoinCourseBloc>(
      () => JoinCourseBloc(
        getPublicCoursesUseCase: sl<GetPublicCoursesUseCase>(),
        joinCourseUseCase: sl<JoinCourseUseCase>(),
      ),
    );
  }
  if (!sl.isRegistered<CourseWorkspaceBloc>()) {
    sl.registerFactoryParam<
      CourseWorkspaceBloc,
      CourseWorkspaceBlocParams,
      void
    >(
      (params, _) => CourseWorkspaceBloc(
        courseId: params.courseId,
        initialTab: params.initialTab,
        isArchivedHint: params.isArchivedHint,
        repository: sl<ICourseRepository>(),
        getCourseDetailUseCase: sl<GetCourseDetailUseCase>(),
        leaveCourseUseCase: sl<LeaveCourseUseCase>(),
        archiveCourseUseCase: sl<ArchiveCourseUseCase>(),
        unarchiveCourseUseCase: sl<UnarchiveCourseUseCase>(),
      ),
    );
  }
  if (!sl.isRegistered<CourseSettingsCubit>()) {
    sl.registerFactory<CourseSettingsCubit>(
      () => CourseSettingsCubit(updateCourseUseCase: sl<UpdateCourseUseCase>()),
    );
  }
  if (!sl.isRegistered<RemoveCourseCubit>()) {
    sl.registerFactory<RemoveCourseCubit>(
      () => RemoveCourseCubit(deleteCourseUseCase: sl<DeleteCourseUseCase>()),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. Feature: Course Announcements & Threaded Comments
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<IAnnouncementLocalDataSource>()) {
    sl.registerLazySingleton<IAnnouncementLocalDataSource>(
      () => AnnouncementLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<IAnnouncementRemoteDataSource>()) {
    sl.registerLazySingleton<IAnnouncementRemoteDataSource>(
      () => AnnouncementRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<IAnnouncementRepository>()) {
    sl.registerLazySingleton<IAnnouncementRepository>(
      () => AnnouncementRepositoryImpl(
        localDataSource: sl<IAnnouncementLocalDataSource>(),
        remoteDataSource: sl<IAnnouncementRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<IAnnouncementRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetAnnouncementsUseCase>()) {
    sl.registerLazySingleton<GetAnnouncementsUseCase>(
      () => GetAnnouncementsUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<GetAnnouncementDetailUseCase>()) {
    sl.registerLazySingleton<GetAnnouncementDetailUseCase>(
      () => GetAnnouncementDetailUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<CreateAnnouncementUseCase>()) {
    sl.registerLazySingleton<CreateAnnouncementUseCase>(
      () => CreateAnnouncementUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateAnnouncementUseCase>()) {
    sl.registerLazySingleton<UpdateAnnouncementUseCase>(
      () => UpdateAnnouncementUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteAnnouncementUseCase>()) {
    sl.registerLazySingleton<DeleteAnnouncementUseCase>(
      () => DeleteAnnouncementUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<GetAnnouncementCommentsUseCase>()) {
    sl.registerLazySingleton<GetAnnouncementCommentsUseCase>(
      () => GetAnnouncementCommentsUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<AddAnnouncementCommentUseCase>()) {
    sl.registerLazySingleton<AddAnnouncementCommentUseCase>(
      () => AddAnnouncementCommentUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateAnnouncementCommentUseCase>()) {
    sl.registerLazySingleton<UpdateAnnouncementCommentUseCase>(
      () => UpdateAnnouncementCommentUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteAnnouncementCommentUseCase>()) {
    sl.registerLazySingleton<DeleteAnnouncementCommentUseCase>(
      () => DeleteAnnouncementCommentUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<TogglePinAnnouncementCommentUseCase>()) {
    sl.registerLazySingleton<TogglePinAnnouncementCommentUseCase>(
      () => TogglePinAnnouncementCommentUseCase(sl<IAnnouncementRepository>()),
    );
  }
  if (!sl.isRegistered<AnnouncementsBloc>()) {
    sl.registerFactoryParam<AnnouncementsBloc, AnnouncementsBlocParams, void>(
      (params, _) => AnnouncementsBloc(
        courseId: params.courseId,
        repository: sl<IAnnouncementRepository>(),
        getAnnouncementsUseCase: sl<GetAnnouncementsUseCase>(),
        getAnnouncementDetailUseCase: sl<GetAnnouncementDetailUseCase>(),
        createAnnouncementUseCase: sl<CreateAnnouncementUseCase>(),
        updateAnnouncementUseCase: sl<UpdateAnnouncementUseCase>(),
        deleteAnnouncementUseCase: sl<DeleteAnnouncementUseCase>(),
      ),
    );
  }
  if (!sl.isRegistered<AnnouncementCommentsCubit>()) {
    sl.registerFactoryParam<
      AnnouncementCommentsCubit,
      AnnouncementCommentsParams,
      void
    >(
      (params, _) => AnnouncementCommentsCubit(
        courseId: params.courseId,
        announcementId: params.announcementId,
        repository: sl<IAnnouncementRepository>(),
        getCommentsUseCase: sl<GetAnnouncementCommentsUseCase>(),
        addCommentUseCase: sl<AddAnnouncementCommentUseCase>(),
        updateCommentUseCase: sl<UpdateAnnouncementCommentUseCase>(),
        deleteCommentUseCase: sl<DeleteAnnouncementCommentUseCase>(),
        togglePinCommentUseCase: sl<TogglePinAnnouncementCommentUseCase>(),
        sessionController: sl<ISessionController>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 7. Feature: Course Content (Modules, Materials & Reordering)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseContentLocalDataSource>()) {
    sl.registerLazySingleton<ICourseContentLocalDataSource>(
      () => CourseContentLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICourseContentRemoteDataSource>()) {
    sl.registerLazySingleton<ICourseContentRemoteDataSource>(
      () => CourseContentRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ICourseContentRepository>()) {
    sl.registerLazySingleton<ICourseContentRepository>(
      () => CourseContentRepositoryImpl(
        localDataSource: sl<ICourseContentLocalDataSource>(),
        remoteDataSource: sl<ICourseContentRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICourseContentRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCourseContentUseCase>()) {
    sl.registerLazySingleton<GetCourseContentUseCase>(
      () => GetCourseContentUseCase(sl<ICourseContentRepository>()),
    );
  }
  if (!sl.isRegistered<CreateMaterialModuleUseCase>()) {
    sl.registerLazySingleton<CreateMaterialModuleUseCase>(
      () => CreateMaterialModuleUseCase(sl<ICourseContentRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateMaterialModuleUseCase>()) {
    sl.registerLazySingleton<UpdateMaterialModuleUseCase>(
      () => UpdateMaterialModuleUseCase(sl<ICourseContentRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteMaterialModuleUseCase>()) {
    sl.registerLazySingleton<DeleteMaterialModuleUseCase>(
      () => DeleteMaterialModuleUseCase(sl<ICourseContentRepository>()),
    );
  }
  if (!sl.isRegistered<ReorderMaterialModulesUseCase>()) {
    sl.registerLazySingleton<ReorderMaterialModulesUseCase>(
      () => ReorderMaterialModulesUseCase(sl<ICourseContentRepository>()),
    );
  }
  if (!sl.isRegistered<UploadCourseMaterialUseCase>()) {
    sl.registerLazySingleton<UploadCourseMaterialUseCase>(
      () => UploadCourseMaterialUseCase(sl<ICourseContentRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateCourseMaterialRestrictionsUseCase>()) {
    sl.registerLazySingleton<UpdateCourseMaterialRestrictionsUseCase>(
      () => UpdateCourseMaterialRestrictionsUseCase(
        sl<ICourseContentRepository>(),
      ),
    );
  }
  if (!sl.isRegistered<DeleteCourseMaterialUseCase>()) {
    sl.registerLazySingleton<DeleteCourseMaterialUseCase>(
      () => DeleteCourseMaterialUseCase(sl<ICourseContentRepository>()),
    );
  }
  if (!sl.isRegistered<ReorderCourseMaterialsUseCase>()) {
    sl.registerLazySingleton<ReorderCourseMaterialsUseCase>(
      () => ReorderCourseMaterialsUseCase(sl<ICourseContentRepository>()),
    );
  }
  if (!sl.isRegistered<CourseContentBloc>()) {
    sl.registerFactoryParam<CourseContentBloc, CourseContentBlocParams, void>(
      (params, _) => CourseContentBloc(
        courseId: params.courseId,
        repository: sl<ICourseContentRepository>(),
        getCourseContentUseCase: sl<GetCourseContentUseCase>(),
        createModuleUseCase: sl<CreateMaterialModuleUseCase>(),
        updateModuleUseCase: sl<UpdateMaterialModuleUseCase>(),
        deleteModuleUseCase: sl<DeleteMaterialModuleUseCase>(),
        reorderModulesUseCase: sl<ReorderMaterialModulesUseCase>(),
        uploadMaterialUseCase: sl<UploadCourseMaterialUseCase>(),
        updateMaterialRestrictionsUseCase:
            sl<UpdateCourseMaterialRestrictionsUseCase>(),
        deleteMaterialUseCase: sl<DeleteCourseMaterialUseCase>(),
        reorderMaterialsUseCase: sl<ReorderCourseMaterialsUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 8. Feature: Encrypted Offline Course Vault (Feature 4B-2)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseOfflineVaultRepository>()) {
    sl.registerLazySingleton<ICourseOfflineVaultRepository>(
      () => CourseOfflineVaultRepositoryImpl(
        vaultService: sl<EncryptedCourseVaultService>(),
        announcementRepository: sl<IAnnouncementRepository>(),
        contentRepository: sl<ICourseContentRepository>(),
        courseRepository: sl<ICourseRepository>(),
        assignmentsRepository: sl<ICourseAssignmentsRepository>(),
        quizzesRepository: sl<ICourseQuizzesRepository>(),
        calendarRepository: sl<ICourseCalendarRepository>(),
        liveSessionsRepository: sl<ICourseLiveSessionsRepository>(),
      ),
    );
  }
  if (!sl.isRegistered<CourseOfflineVaultCubit>()) {
    sl.registerFactoryParam<
      CourseOfflineVaultCubit,
      CourseOfflineVaultCubitParams,
      void
    >(
      (params, _) => CourseOfflineVaultCubit(
        courseId: params.courseId,
        repository: sl<ICourseOfflineVaultRepository>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 9. Feature: Course People (Roster, Waitlist & Role Management)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICoursePeopleLocalDataSource>()) {
    sl.registerLazySingleton<ICoursePeopleLocalDataSource>(
      () => CoursePeopleLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICoursePeopleRemoteDataSource>()) {
    sl.registerLazySingleton<ICoursePeopleRemoteDataSource>(
      () => CoursePeopleRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ICoursePeopleRepository>()) {
    sl.registerLazySingleton<ICoursePeopleRepository>(
      () => CoursePeopleRepositoryImpl(
        localDataSource: sl<ICoursePeopleLocalDataSource>(),
        remoteDataSource: sl<ICoursePeopleRemoteDataSource>(),
        courseRepository: sl<ICourseRepository>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICoursePeopleRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCoursePeopleUseCase>()) {
    sl.registerLazySingleton<GetCoursePeopleUseCase>(
      () => GetCoursePeopleUseCase(sl<ICoursePeopleRepository>()),
    );
  }
  if (!sl.isRegistered<RespondToEnrollmentUseCase>()) {
    sl.registerLazySingleton<RespondToEnrollmentUseCase>(
      () => RespondToEnrollmentUseCase(sl<ICoursePeopleRepository>()),
    );
  }
  if (!sl.isRegistered<RespondToEnrollmentsBulkUseCase>()) {
    sl.registerLazySingleton<RespondToEnrollmentsBulkUseCase>(
      () => RespondToEnrollmentsBulkUseCase(sl<ICoursePeopleRepository>()),
    );
  }
  if (!sl.isRegistered<ManageEnrollmentUseCase>()) {
    sl.registerLazySingleton<ManageEnrollmentUseCase>(
      () => ManageEnrollmentUseCase(sl<ICoursePeopleRepository>()),
    );
  }
  if (!sl.isRegistered<ResetStudentDeviceUseCase>()) {
    sl.registerLazySingleton<ResetStudentDeviceUseCase>(
      () => ResetStudentDeviceUseCase(sl<ICoursePeopleRepository>()),
    );
  }
  if (!sl.isRegistered<CoursePeopleBloc>()) {
    sl.registerFactoryParam<CoursePeopleBloc, CoursePeopleBlocParams, void>(
      (params, _) => CoursePeopleBloc(
        courseId: params.courseId,
        repository: sl<ICoursePeopleRepository>(),
        getCoursePeopleUseCase: sl<GetCoursePeopleUseCase>(),
        respondToEnrollmentUseCase: sl<RespondToEnrollmentUseCase>(),
        respondToEnrollmentsBulkUseCase: sl<RespondToEnrollmentsBulkUseCase>(),
        manageEnrollmentUseCase: sl<ManageEnrollmentUseCase>(),
        resetStudentDeviceUseCase: sl<ResetStudentDeviceUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 10. Feature: Course Attendance (Step A — QR Display, Scans & Check-In)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseAttendanceLocalDataSource>()) {
    sl.registerLazySingleton<ICourseAttendanceLocalDataSource>(
      () => CourseAttendanceLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICourseAttendanceRemoteDataSource>()) {
    sl.registerLazySingleton<ICourseAttendanceRemoteDataSource>(
      () => CourseAttendanceRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ICourseAttendanceRepository>()) {
    sl.registerLazySingleton<ICourseAttendanceRepository>(
      () => CourseAttendanceRepositoryImpl(
        localDataSource: sl<ICourseAttendanceLocalDataSource>(),
        remoteDataSource: sl<ICourseAttendanceRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICourseAttendanceRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCourseAttendanceUseCase>()) {
    sl.registerLazySingleton<GetCourseAttendanceUseCase>(
      () => GetCourseAttendanceUseCase(sl<ICourseAttendanceRepository>()),
    );
  }
  if (!sl.isRegistered<GenerateAttendanceQrUseCase>()) {
    sl.registerLazySingleton<GenerateAttendanceQrUseCase>(
      () => GenerateAttendanceQrUseCase(sl<ICourseAttendanceRepository>()),
    );
  }
  if (!sl.isRegistered<AddStudentAttendanceUseCase>()) {
    sl.registerLazySingleton<AddStudentAttendanceUseCase>(
      () => AddStudentAttendanceUseCase(sl<ICourseAttendanceRepository>()),
    );
  }
  if (!sl.isRegistered<RemoveAttendanceScanUseCase>()) {
    sl.registerLazySingleton<RemoveAttendanceScanUseCase>(
      () => RemoveAttendanceScanUseCase(sl<ICourseAttendanceRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteAttendanceTopicUseCase>()) {
    sl.registerLazySingleton<DeleteAttendanceTopicUseCase>(
      () => DeleteAttendanceTopicUseCase(sl<ICourseAttendanceRepository>()),
    );
  }
  if (!sl.isRegistered<PublishAttendanceGradesUseCase>()) {
    sl.registerLazySingleton<PublishAttendanceGradesUseCase>(
      () => PublishAttendanceGradesUseCase(sl<ICourseAttendanceRepository>()),
    );
  }
  if (!sl.isRegistered<ScanAttendanceCodeUseCase>()) {
    sl.registerLazySingleton<ScanAttendanceCodeUseCase>(
      () => ScanAttendanceCodeUseCase(sl<ICourseAttendanceRepository>()),
    );
  }
  if (!sl.isRegistered<CourseAttendanceBloc>()) {
    sl.registerFactoryParam<
      CourseAttendanceBloc,
      CourseAttendanceBlocParams,
      void
    >(
      (params, _) => CourseAttendanceBloc(
        courseId: params.courseId,
        initialIsStudentView: params.isStudentView,
        repository: sl<ICourseAttendanceRepository>(),
        getCourseAttendanceUseCase: sl<GetCourseAttendanceUseCase>(),
        generateAttendanceQrUseCase: sl<GenerateAttendanceQrUseCase>(),
        addStudentAttendanceUseCase: sl<AddStudentAttendanceUseCase>(),
        removeAttendanceScanUseCase: sl<RemoveAttendanceScanUseCase>(),
        deleteAttendanceTopicUseCase: sl<DeleteAttendanceTopicUseCase>(),
        publishAttendanceGradesUseCase: sl<PublishAttendanceGradesUseCase>(),
        scanAttendanceCodeUseCase: sl<ScanAttendanceCodeUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 11. Feature: Course Calendar (Step A — Events, Weekly Series & Purge)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseCalendarLocalDataSource>()) {
    sl.registerLazySingleton<ICourseCalendarLocalDataSource>(
      () => CourseCalendarLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICourseCalendarRemoteDataSource>()) {
    sl.registerLazySingleton<ICourseCalendarRemoteDataSource>(
      () => CourseCalendarRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ICourseCalendarRepository>()) {
    sl.registerLazySingleton<ICourseCalendarRepository>(
      () => CourseCalendarRepositoryImpl(
        localDataSource: sl<ICourseCalendarLocalDataSource>(),
        remoteDataSource: sl<ICourseCalendarRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICourseCalendarRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCourseCalendarEventsUseCase>()) {
    sl.registerLazySingleton<GetCourseCalendarEventsUseCase>(
      () => GetCourseCalendarEventsUseCase(sl<ICourseCalendarRepository>()),
    );
  }
  if (!sl.isRegistered<CreateCourseCalendarEventUseCase>()) {
    sl.registerLazySingleton<CreateCourseCalendarEventUseCase>(
      () => CreateCourseCalendarEventUseCase(sl<ICourseCalendarRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateCourseCalendarEventUseCase>()) {
    sl.registerLazySingleton<UpdateCourseCalendarEventUseCase>(
      () => UpdateCourseCalendarEventUseCase(sl<ICourseCalendarRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteCourseCalendarEventUseCase>()) {
    sl.registerLazySingleton<DeleteCourseCalendarEventUseCase>(
      () => DeleteCourseCalendarEventUseCase(sl<ICourseCalendarRepository>()),
    );
  }
  if (!sl.isRegistered<CourseCalendarBloc>()) {
    sl.registerFactoryParam<CourseCalendarBloc, CourseCalendarBlocParams, void>(
      (params, _) => CourseCalendarBloc(
        courseId: params.courseId,
        repository: sl<ICourseCalendarRepository>(),
        getCourseCalendarEventsUseCase: sl<GetCourseCalendarEventsUseCase>(),
        createCourseCalendarEventUseCase:
            sl<CreateCourseCalendarEventUseCase>(),
        updateCourseCalendarEventUseCase:
            sl<UpdateCourseCalendarEventUseCase>(),
        deleteCourseCalendarEventUseCase:
            sl<DeleteCourseCalendarEventUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 12. Feature: Global Aggregated & Personal Calendar (Step B)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICalendarLocalDataSource>()) {
    sl.registerLazySingleton<ICalendarLocalDataSource>(
      () => CalendarLocalDataSourceImpl(storageService: sl<StorageService>()),
    );
  }
  if (!sl.isRegistered<ICalendarRemoteDataSource>()) {
    sl.registerLazySingleton<ICalendarRemoteDataSource>(
      () => CalendarRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ICalendarRepository>()) {
    sl.registerLazySingleton<ICalendarRepository>(
      () => CalendarRepositoryImpl(
        localDataSource: sl<ICalendarLocalDataSource>(),
        remoteDataSource: sl<ICalendarRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICalendarRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetAggregatedCalendarUseCase>()) {
    sl.registerLazySingleton<GetAggregatedCalendarUseCase>(
      () => GetAggregatedCalendarUseCase(sl<ICalendarRepository>()),
    );
  }
  if (!sl.isRegistered<CreatePersonalEventUseCase>()) {
    sl.registerLazySingleton<CreatePersonalEventUseCase>(
      () => CreatePersonalEventUseCase(sl<ICalendarRepository>()),
    );
  }
  if (!sl.isRegistered<UpdatePersonalEventUseCase>()) {
    sl.registerLazySingleton<UpdatePersonalEventUseCase>(
      () => UpdatePersonalEventUseCase(sl<ICalendarRepository>()),
    );
  }
  if (!sl.isRegistered<DeletePersonalEventUseCase>()) {
    sl.registerLazySingleton<DeletePersonalEventUseCase>(
      () => DeletePersonalEventUseCase(sl<ICalendarRepository>()),
    );
  }
  if (!sl.isRegistered<CalendarBloc>()) {
    sl.registerFactory<CalendarBloc>(
      () => CalendarBloc(
        repository: sl<ICalendarRepository>(),
        getAggregatedCalendarUseCase: sl<GetAggregatedCalendarUseCase>(),
        createPersonalEventUseCase: sl<CreatePersonalEventUseCase>(),
        updatePersonalEventUseCase: sl<UpdatePersonalEventUseCase>(),
        deletePersonalEventUseCase: sl<DeletePersonalEventUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 13. Feature: Course Classwork — Part A1 (Assignments & Student Submissions)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseAssignmentsLocalDataSource>()) {
    sl.registerLazySingleton<ICourseAssignmentsLocalDataSource>(
      () => CourseAssignmentsLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICourseAssignmentsRemoteDataSource>()) {
    sl.registerLazySingleton<ICourseAssignmentsRemoteDataSource>(
      () => CourseAssignmentsRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ICourseAssignmentsRepository>()) {
    sl.registerLazySingleton<ICourseAssignmentsRepository>(
      () => CourseAssignmentsRepositoryImpl(
        localDataSource: sl<ICourseAssignmentsLocalDataSource>(),
        remoteDataSource: sl<ICourseAssignmentsRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICourseAssignmentsRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCourseAssignmentsUseCase>()) {
    sl.registerLazySingleton<GetCourseAssignmentsUseCase>(
      () => GetCourseAssignmentsUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<GetAssignmentDetailUseCase>()) {
    sl.registerLazySingleton<GetAssignmentDetailUseCase>(
      () => GetAssignmentDetailUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<CreateAssignmentUseCase>()) {
    sl.registerLazySingleton<CreateAssignmentUseCase>(
      () => CreateAssignmentUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateAssignmentUseCase>()) {
    sl.registerLazySingleton<UpdateAssignmentUseCase>(
      () => UpdateAssignmentUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteAssignmentUseCase>()) {
    sl.registerLazySingleton<DeleteAssignmentUseCase>(
      () => DeleteAssignmentUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<GetMyAssignmentSubmissionUseCase>()) {
    sl.registerLazySingleton<GetMyAssignmentSubmissionUseCase>(
      () =>
          GetMyAssignmentSubmissionUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<SubmitAssignmentUseCase>()) {
    sl.registerLazySingleton<SubmitAssignmentUseCase>(
      () => SubmitAssignmentUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteMySubmissionUseCase>()) {
    sl.registerLazySingleton<DeleteMySubmissionUseCase>(
      () => DeleteMySubmissionUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<GetAssignmentSubmissionsUseCase>()) {
    sl.registerLazySingleton<GetAssignmentSubmissionsUseCase>(
      () => GetAssignmentSubmissionsUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<GetInstructorSubmissionDetailUseCase>()) {
    sl.registerLazySingleton<GetInstructorSubmissionDetailUseCase>(
      () => GetInstructorSubmissionDetailUseCase(
        sl<ICourseAssignmentsRepository>(),
      ),
    );
  }
  if (!sl.isRegistered<GradeAssignmentSubmissionUseCase>()) {
    sl.registerLazySingleton<GradeAssignmentSubmissionUseCase>(
      () =>
          GradeAssignmentSubmissionUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<PublishAssignmentGradesUseCase>()) {
    sl.registerLazySingleton<PublishAssignmentGradesUseCase>(
      () => PublishAssignmentGradesUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<GetPlagiarismReportUseCase>()) {
    sl.registerLazySingleton<GetPlagiarismReportUseCase>(
      () => GetPlagiarismReportUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<UpdatePlagiarismStatusUseCase>()) {
    sl.registerLazySingleton<UpdatePlagiarismStatusUseCase>(
      () => UpdatePlagiarismStatusUseCase(sl<ICourseAssignmentsRepository>()),
    );
  }
  if (!sl.isRegistered<ClassworkBloc>()) {
    sl.registerFactoryParam<ClassworkBloc, ClassworkBlocParams, void>(
      (params, _) => ClassworkBloc(
        courseId: params.courseId,
        repository: sl<ICourseAssignmentsRepository>(),
        getAssignmentsUseCase: sl<GetCourseAssignmentsUseCase>(),
        getAssignmentDetailUseCase: sl<GetAssignmentDetailUseCase>(),
        createAssignmentUseCase: sl<CreateAssignmentUseCase>(),
        updateAssignmentUseCase: sl<UpdateAssignmentUseCase>(),
        deleteAssignmentUseCase: sl<DeleteAssignmentUseCase>(),
        getMySubmissionUseCase: sl<GetMyAssignmentSubmissionUseCase>(),
        submitAssignmentUseCase: sl<SubmitAssignmentUseCase>(),
        deleteMySubmissionUseCase: sl<DeleteMySubmissionUseCase>(),
      ),
    );
  }
  if (!sl.isRegistered<AssignmentSubmissionsBloc>()) {
    sl.registerFactoryParam<
      AssignmentSubmissionsBloc,
      AssignmentSubmissionsBlocParams,
      void
    >(
      (params, _) => AssignmentSubmissionsBloc(
        courseId: params.courseId,
        assignmentId: params.assignmentId,
        courseRepository: sl<ICourseRepository>(),
        assignmentsRepository: sl<ICourseAssignmentsRepository>(),
        getCourseDetailUseCase: sl<GetCourseDetailUseCase>(),
        getAssignmentDetailUseCase: sl<GetAssignmentDetailUseCase>(),
        getAssignmentSubmissionsUseCase: sl<GetAssignmentSubmissionsUseCase>(),
        getInstructorSubmissionDetailUseCase:
            sl<GetInstructorSubmissionDetailUseCase>(),
        gradeSubmissionUseCase: sl<GradeAssignmentSubmissionUseCase>(),
        publishGradesUseCase: sl<PublishAssignmentGradesUseCase>(),
        getPlagiarismReportUseCase: sl<GetPlagiarismReportUseCase>(),
        updatePlagiarismStatusUseCase: sl<UpdatePlagiarismStatusUseCase>(),
        initialCourse: params.initialCourse,
        initialAssignment: params.initialAssignment,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 14. Feature: Course Classwork — Part B1 (Quizzes List & Instructor CRUD)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseQuizzesLocalDataSource>()) {
    sl.registerLazySingleton<ICourseQuizzesLocalDataSource>(
      () => CourseQuizzesLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICourseQuizzesRemoteDataSource>()) {
    sl.registerLazySingleton<ICourseQuizzesRemoteDataSource>(
      () => CourseQuizzesRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ICourseQuizzesRepository>()) {
    sl.registerLazySingleton<ICourseQuizzesRepository>(
      () => CourseQuizzesRepositoryImpl(
        localDataSource: sl<ICourseQuizzesLocalDataSource>(),
        remoteDataSource: sl<ICourseQuizzesRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICourseQuizzesRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCourseQuizzesUseCase>()) {
    sl.registerLazySingleton<GetCourseQuizzesUseCase>(
      () => GetCourseQuizzesUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<GetQuizDetailUseCase>()) {
    sl.registerLazySingleton<GetQuizDetailUseCase>(
      () => GetQuizDetailUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<CreateQuizUseCase>()) {
    sl.registerLazySingleton<CreateQuizUseCase>(
      () => CreateQuizUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateQuizUseCase>()) {
    sl.registerLazySingleton<UpdateQuizUseCase>(
      () => UpdateQuizUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteQuizUseCase>()) {
    sl.registerLazySingleton<DeleteQuizUseCase>(
      () => DeleteQuizUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<SubmitQuizUseCase>()) {
    sl.registerLazySingleton<SubmitQuizUseCase>(
      () => SubmitQuizUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<GetQuizSubmissionsUseCase>()) {
    sl.registerLazySingleton<GetQuizSubmissionsUseCase>(
      () => GetQuizSubmissionsUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<GetQuizSubmissionDetailUseCase>()) {
    sl.registerLazySingleton<GetQuizSubmissionDetailUseCase>(
      () => GetQuizSubmissionDetailUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<GradeQuizQuestionAnswerUseCase>()) {
    sl.registerLazySingleton<GradeQuizQuestionAnswerUseCase>(
      () => GradeQuizQuestionAnswerUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<GradeQuizSubmissionUseCase>()) {
    sl.registerLazySingleton<GradeQuizSubmissionUseCase>(
      () => GradeQuizSubmissionUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<PublishQuizGradesUseCase>()) {
    sl.registerLazySingleton<PublishQuizGradesUseCase>(
      () => PublishQuizGradesUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<GetCheatingDetectionReportUseCase>()) {
    sl.registerLazySingleton<GetCheatingDetectionReportUseCase>(
      () => GetCheatingDetectionReportUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<GetViolationCapturesUseCase>()) {
    sl.registerLazySingleton<GetViolationCapturesUseCase>(
      () => GetViolationCapturesUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<GetViolationCaptureBytesUseCase>()) {
    sl.registerLazySingleton<GetViolationCaptureBytesUseCase>(
      () => GetViolationCaptureBytesUseCase(sl<ICourseQuizzesRepository>()),
    );
  }
  if (!sl.isRegistered<IQuizProctoringRecorder>()) {
    sl.registerFactory<IQuizProctoringRecorder>(
      () => CameraQuizProctoringRecorder(),
    );
  }
  if (!sl.isRegistered<CourseQuizzesBloc>()) {
    sl.registerFactoryParam<CourseQuizzesBloc, CourseQuizzesBlocParams, void>(
      (params, _) => CourseQuizzesBloc(
        courseId: params.courseId,
        repository: sl<ICourseQuizzesRepository>(),
        getQuizzesUseCase: sl<GetCourseQuizzesUseCase>(),
        getQuizDetailUseCase: sl<GetQuizDetailUseCase>(),
        createQuizUseCase: sl<CreateQuizUseCase>(),
        updateQuizUseCase: sl<UpdateQuizUseCase>(),
        deleteQuizUseCase: sl<DeleteQuizUseCase>(),
      ),
    );
  }
  if (!sl.isRegistered<QuizTakeBloc>()) {
    sl.registerFactoryParam<QuizTakeBloc, QuizTakeBlocParams, void>(
      (params, _) => QuizTakeBloc(
        courseId: params.courseId,
        quizId: params.quizId,
        courseRepository: sl<ICourseRepository>(),
        quizzesRepository: sl<ICourseQuizzesRepository>(),
        getCourseDetailUseCase: sl<GetCourseDetailUseCase>(),
        getCourseQuizzesUseCase: sl<GetCourseQuizzesUseCase>(),
        getQuizDetailUseCase: sl<GetQuizDetailUseCase>(),
        submitQuizUseCase: sl<SubmitQuizUseCase>(),
        recorder: params.recorderOverride ?? sl<IQuizProctoringRecorder>(),
        lifecycleNotifier: sl<AppLifecycleNotifier>(),
        nowUtc: params.nowUtcOverride,
      ),
    );
  }
  if (!sl.isRegistered<QuizSubmissionsBloc>()) {
    sl.registerFactoryParam<
      QuizSubmissionsBloc,
      QuizSubmissionsBlocParams,
      void
    >(
      (params, _) => QuizSubmissionsBloc(
        courseId: params.courseId,
        quizId: params.quizId,
        courseRepository: sl<ICourseRepository>(),
        quizzesRepository: sl<ICourseQuizzesRepository>(),
        getCourseDetailUseCase: sl<GetCourseDetailUseCase>(),
        getQuizDetailUseCase: sl<GetQuizDetailUseCase>(),
        getQuizSubmissionsUseCase: sl<GetQuizSubmissionsUseCase>(),
        getQuizSubmissionDetailUseCase: sl<GetQuizSubmissionDetailUseCase>(),
        gradeQuestionAnswerUseCase: sl<GradeQuizQuestionAnswerUseCase>(),
        gradeQuizSubmissionUseCase: sl<GradeQuizSubmissionUseCase>(),
        publishQuizGradesUseCase: sl<PublishQuizGradesUseCase>(),
        getCheatingDetectionReportUseCase:
            sl<GetCheatingDetectionReportUseCase>(),
        getViolationCapturesUseCase: sl<GetViolationCapturesUseCase>(),
        getViolationCaptureBytesUseCase: sl<GetViolationCaptureBytesUseCase>(),
        initialCourse: params.initialCourse,
        initialQuiz: params.initialQuiz,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 14. Feature: Course Grades (Gradebook, Inline Scoring & Excel Import/Export)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseGradesLocalDataSource>()) {
    sl.registerLazySingleton<ICourseGradesLocalDataSource>(
      () => CourseGradesLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICourseGradesRemoteDataSource>()) {
    sl.registerLazySingleton<ICourseGradesRemoteDataSource>(
      () => CourseGradesRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<ICourseGradesRepository>()) {
    sl.registerLazySingleton<ICourseGradesRepository>(
      () => CourseGradesRepositoryImpl(
        localDataSource: sl<ICourseGradesLocalDataSource>(),
        remoteDataSource: sl<ICourseGradesRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICourseGradesRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCourseGradebookUseCase>()) {
    sl.registerLazySingleton<GetCourseGradebookUseCase>(
      () => GetCourseGradebookUseCase(sl<ICourseGradesRepository>()),
    );
  }
  if (!sl.isRegistered<AssignStudentGradeUseCase>()) {
    sl.registerLazySingleton<AssignStudentGradeUseCase>(
      () => AssignStudentGradeUseCase(sl<ICourseGradesRepository>()),
    );
  }
  if (!sl.isRegistered<UpdateGradeItemTotalPointsUseCase>()) {
    sl.registerLazySingleton<UpdateGradeItemTotalPointsUseCase>(
      () => UpdateGradeItemTotalPointsUseCase(sl<ICourseGradesRepository>()),
    );
  }
  if (!sl.isRegistered<ReorderGradeItemsUseCase>()) {
    sl.registerLazySingleton<ReorderGradeItemsUseCase>(
      () => ReorderGradeItemsUseCase(sl<ICourseGradesRepository>()),
    );
  }
  if (!sl.isRegistered<ImportExternalGradesUseCase>()) {
    sl.registerLazySingleton<ImportExternalGradesUseCase>(
      () => ImportExternalGradesUseCase(sl<ICourseGradesRepository>()),
    );
  }
  if (!sl.isRegistered<DownloadGradebookUseCase>()) {
    sl.registerLazySingleton<DownloadGradebookUseCase>(
      () => DownloadGradebookUseCase(sl<ICourseGradesRepository>()),
    );
  }
  if (!sl.isRegistered<CourseGradesBloc>()) {
    sl.registerFactoryParam<CourseGradesBloc, CourseGradesBlocParams, void>(
      (params, _) => CourseGradesBloc(
        courseId: params.courseId,
        initialIsStudentView: params.isStudentView,
        repository: sl<ICourseGradesRepository>(),
        getCourseGradebookUseCase: sl<GetCourseGradebookUseCase>(),
        assignStudentGradeUseCase: sl<AssignStudentGradeUseCase>(),
        updateGradeItemTotalPointsUseCase:
            sl<UpdateGradeItemTotalPointsUseCase>(),
        reorderGradeItemsUseCase: sl<ReorderGradeItemsUseCase>(),
        importExternalGradesUseCase: sl<ImportExternalGradesUseCase>(),
        downloadGradebookUseCase: sl<DownloadGradebookUseCase>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 14B. Feature: Course Live Sessions (Jitsi WebView, Anti-Capture & Watermark)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<ICourseLiveSessionsLocalDataSource>()) {
    sl.registerLazySingleton<ICourseLiveSessionsLocalDataSource>(
      () => CourseLiveSessionsLocalDataSourceImpl(
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
  }
  if (!sl.isRegistered<ICourseLiveSessionsRemoteDataSource>()) {
    sl.registerLazySingleton<ICourseLiveSessionsRemoteDataSource>(
      () => CourseLiveSessionsRemoteDataSourceImpl(
        apiClient: sl<ApiClient>(),
        deviceContextService: sl.isRegistered<DeviceContextService>()
            ? sl<DeviceContextService>()
            : null,
      ),
    );
  }
  if (!sl.isRegistered<ICourseLiveSessionsRepository>()) {
    sl.registerLazySingleton<ICourseLiveSessionsRepository>(
      () => CourseLiveSessionsRepositoryImpl(
        localDataSource: sl<ICourseLiveSessionsLocalDataSource>(),
        remoteDataSource: sl<ICourseLiveSessionsRemoteDataSource>(),
        storageService: sl<StorageService>(),
        securityPurger: sl<CourseCacheSecurityPurger>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<ICourseLiveSessionsRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetCourseLiveSessionsUseCase>()) {
    sl.registerLazySingleton<GetCourseLiveSessionsUseCase>(
      () => GetCourseLiveSessionsUseCase(sl<ICourseLiveSessionsRepository>()),
    );
  }
  if (!sl.isRegistered<CreateLiveSessionUseCase>()) {
    sl.registerLazySingleton<CreateLiveSessionUseCase>(
      () => CreateLiveSessionUseCase(sl<ICourseLiveSessionsRepository>()),
    );
  }
  if (!sl.isRegistered<StartLiveSessionUseCase>()) {
    sl.registerLazySingleton<StartLiveSessionUseCase>(
      () => StartLiveSessionUseCase(sl<ICourseLiveSessionsRepository>()),
    );
  }
  if (!sl.isRegistered<EndLiveSessionUseCase>()) {
    sl.registerLazySingleton<EndLiveSessionUseCase>(
      () => EndLiveSessionUseCase(sl<ICourseLiveSessionsRepository>()),
    );
  }
  if (!sl.isRegistered<DeleteLiveSessionUseCase>()) {
    sl.registerLazySingleton<DeleteLiveSessionUseCase>(
      () => DeleteLiveSessionUseCase(sl<ICourseLiveSessionsRepository>()),
    );
  }
  if (!sl.isRegistered<JoinLiveSessionUseCase>()) {
    sl.registerLazySingleton<JoinLiveSessionUseCase>(
      () => JoinLiveSessionUseCase(sl<ICourseLiveSessionsRepository>()),
    );
  }
  if (!sl.isRegistered<ReportLiveSessionViolationUseCase>()) {
    sl.registerLazySingleton<ReportLiveSessionViolationUseCase>(
      () => ReportLiveSessionViolationUseCase(
        sl<ICourseLiveSessionsRepository>(),
      ),
    );
  }
  if (!sl.isRegistered<GetLiveSessionViolationsUseCase>()) {
    sl.registerLazySingleton<GetLiveSessionViolationsUseCase>(
      () =>
          GetLiveSessionViolationsUseCase(sl<ICourseLiveSessionsRepository>()),
    );
  }
  if (!sl.isRegistered<IJitsiRoomController>()) {
    sl.registerFactory<IJitsiRoomController>(
      () => WebViewJitsiRoomController(),
    );
  }
  if (!sl.isRegistered<CourseLiveSessionsBloc>()) {
    sl.registerFactoryParam<
      CourseLiveSessionsBloc,
      CourseLiveSessionsBlocParams,
      void
    >(
      (params, _) => CourseLiveSessionsBloc(
        courseId: params.courseId,
        repository: sl<ICourseLiveSessionsRepository>(),
        getLiveSessionsUseCase: sl<GetCourseLiveSessionsUseCase>(),
        createLiveSessionUseCase: sl<CreateLiveSessionUseCase>(),
        startLiveSessionUseCase: sl<StartLiveSessionUseCase>(),
        endLiveSessionUseCase: sl<EndLiveSessionUseCase>(),
        deleteLiveSessionUseCase: sl<DeleteLiveSessionUseCase>(),
        getViolationsUseCase: sl<GetLiveSessionViolationsUseCase>(),
      ),
    );
  }
  if (!sl.isRegistered<LiveSessionRoomBloc>()) {
    sl.registerFactoryParam<
      LiveSessionRoomBloc,
      LiveSessionRoomBlocParams,
      void
    >(
      (params, _) => LiveSessionRoomBloc(
        courseId: params.courseId,
        sessionId: params.sessionId,
        joinLiveSessionUseCase: sl<JoinLiveSessionUseCase>(),
        reportViolationUseCase: sl<ReportLiveSessionViolationUseCase>(),
        permissionsService: sl<LiveMediaPermissionsService>(),
        windowSecurityService: sl<WindowSecurityService>(),
        roomController:
            params.roomControllerOverride ?? sl<IJitsiRoomController>(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 15. Feature: Notifications (Global Root Tier)
  // ---------------------------------------------------------------------------
  if (!sl.isRegistered<INotificationsLocalDataSource>()) {
    sl.registerLazySingleton<INotificationsLocalDataSource>(
      () => NotificationsLocalDataSourceImpl(
        storageService: sl<StorageService>(),
      ),
    );
  }
  if (!sl.isRegistered<INotificationsRemoteDataSource>()) {
    sl.registerLazySingleton<INotificationsRemoteDataSource>(
      () => NotificationsRemoteDataSourceImpl(apiClient: sl<ApiClient>()),
    );
  }
  if (!sl.isRegistered<INotificationsRepository>()) {
    sl.registerLazySingleton<INotificationsRepository>(
      () => NotificationsRepositoryImpl(
        localDataSource: sl<INotificationsLocalDataSource>(),
        remoteDataSource: sl<INotificationsRemoteDataSource>(),
        storageService: sl<StorageService>(),
      ),
    );
    sl<SessionManager>().registerHydrationReset(
      () => sl<INotificationsRepository>().resetHydration(),
    );
  }
  if (!sl.isRegistered<GetNotificationsUseCase>()) {
    sl.registerLazySingleton<GetNotificationsUseCase>(
      () => GetNotificationsUseCase(sl<INotificationsRepository>()),
    );
  }
  if (!sl.isRegistered<MarkNotificationReadUseCase>()) {
    sl.registerLazySingleton<MarkNotificationReadUseCase>(
      () => MarkNotificationReadUseCase(sl<INotificationsRepository>()),
    );
  }
  if (!sl.isRegistered<MarkAllNotificationsReadUseCase>()) {
    sl.registerLazySingleton<MarkAllNotificationsReadUseCase>(
      () => MarkAllNotificationsReadUseCase(sl<INotificationsRepository>()),
    );
  }
  if (!sl.isRegistered<NotificationsBloc>()) {
    sl.registerLazySingleton<NotificationsBloc>(
      () => NotificationsBloc(
        repository: sl<INotificationsRepository>(),
        getNotificationsUseCase: sl<GetNotificationsUseCase>(),
        markNotificationReadUseCase: sl<MarkNotificationReadUseCase>(),
        markAllNotificationsReadUseCase: sl<MarkAllNotificationsReadUseCase>(),
        refreshBus: sl<NotificationsRefreshBus>(),
      ),
    );
  }
}
