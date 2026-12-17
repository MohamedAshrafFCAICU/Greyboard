/// Centralized storage keys for Hive CE boxes, preference entries, and secure storage.
class StorageKeys {
  const StorageKeys._();

  // ---------------------------------------------------------------------------
  // Global Device Boxes (Opened once in StorageService.initGlobal)
  // ---------------------------------------------------------------------------
  static const String appPrefsBox = 'app_prefs_box';
  static const String userProfileBox = 'user_profile_box';

  // ---------------------------------------------------------------------------
  // User-Scoped Feature Boxes (Registered in StorageService)
  // ---------------------------------------------------------------------------
  static const String profileBox = 'profile_box';
  static const String profileRecordKey = 'current_profile';
  static const String coursesBox = 'courses_box';
  static const String archivedCoursesBox = 'archived_courses_box';
  static const String courseDetailsBox = 'course_details_box';
  static const String announcementsBox = 'announcements_box';
  static const String announcementCommentsBox = 'announcement_comments_box';
  static const String courseContentBox = 'course_content_box';
  static const String coursePeopleBox = 'course_people_box';
  static const String courseAttendanceBox = 'course_attendance_box';
  static const String courseCalendarBox = 'course_calendar_box';
  static const String courseGradesBox = 'course_grades_box';
  static const String assignmentsBox = 'assignments_box';
  static const String quizzesBox = 'quizzes_box';
  static const String liveSessionsBox = 'live_sessions_box';
  static const String personalCalendarBox = 'personal_calendar_box';
  static const String notificationsBox = 'notifications_box';
  static const String pdfReaderStateBox = 'pdf_reader_state_box';
  static const String mediaPlayerStateBox = 'media_player_state_box';
  static const String offlineVaultIndexBox = 'offline_vault_index_box';

  // ---------------------------------------------------------------------------
  // Global Preference Keys (Stored in app_prefs_box)
  // ---------------------------------------------------------------------------
  static const String themeModeKey = 'theme_mode';
  static const String languageCodeKey = 'language_code';
  static const String onboardingCompletedKey = 'onboarding_completed';
  static const String biometricLockEnabledKey = 'biometric_lock_enabled';
  static const String notificationsEnabledKey = 'notifications_enabled';
  static const String notificationPermissionPromptedKey =
      'notification_permission_prompted';
  static const String fcmRegisteredTokenMetaKey = 'fcm_registered_token_meta';
  static const String deviceIdKey = 'device_id';
  static const String drawerFavoritesKeyPrefix = 'drawer_favorites_';

  // ---------------------------------------------------------------------------
  // Identity & Token Keys (Stored in FlutterSecureStorage / user_profile_box)
  // ---------------------------------------------------------------------------
  static const String cachedUserKey = 'cached_user';
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userIdKey = 'auth_user_id';
  static const String userFullNameKey = 'auth_user_full_name';
  static const String userEmailKey = 'auth_user_email';
  static const String userRoleKey = 'auth_user_role';
  static const String expiresAtKey = 'auth_expires_at';
  static const String rememberMeKey = 'auth_remember_me';
  static const String needsProfileCompletionKey =
      'auth_needs_profile_completion';
  static const String ephemeralUserIdKey = 'auth_ephemeral_user_id';
  static const String hiveEncryptionKey = 'HIVE_ENCRYPTION_KEY_V1';

  /// Returns the user-scoped FlutterSecureStorage key holding the 256-bit AES
  /// key for the encrypted `.gbenc` offline vault.
  static String offlineVaultMasterKey(String sanitizedUserId) =>
      'gb_offline_vault_key_${sanitizedUserId}_v1';

  // ---------------------------------------------------------------------------
  // Optional Remote Endpoint Failover Secure Storage Keys
  // ---------------------------------------------------------------------------
  static const String remoteEndpointBaseUrlKey =
      'GREYBOARD_ACTIVE_API_BASE_URL';
  static const String remoteEndpointApiKeyKey = 'GREYBOARD_ACTIVE_API_KEY';
  static const String remoteEndpointConfigVersionKey =
      'GREYBOARD_ACTIVE_CONFIG_VERSION';
  static const String remoteEndpointFallbackUrlsKey =
      'GREYBOARD_ACTIVE_FALLBACK_URLS';

  /// Prefix used to identify repository metadata stored inside feature boxes.
  /// Must be filtered out during domain data iteration.
  static const String metaPrefix = '__meta_';
}
