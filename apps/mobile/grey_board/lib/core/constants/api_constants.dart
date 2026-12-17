import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, kReleaseMode;
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Central API base URL, timeout durations, header keys, and generic auth paths.
///
/// Precedence: `--dart-define` > non-release `.env` > platform loopback default.
class ApiConstants {
  const ApiConstants._();

  static const String _defineApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );
  static const String _defineLocalApiBaseUrl = String.fromEnvironment(
    'LOCAL_API_BASE_URL',
  );
  static const String _defineApiKey = String.fromEnvironment('API_KEY');
  static const String _defineServerApiKey = String.fromEnvironment(
    'SERVER_API_KEY',
  );
  static const String _defineGoogleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const String _defineGoogleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
  );
  static const String _defineMicrosoftClientId = String.fromEnvironment(
    'MICROSOFT_CLIENT_ID',
  );
  static const String _defineMicrosoftTenantId = String.fromEnvironment(
    'MICROSOFT_TENANT_ID',
  );
  static const String _defineMicrosoftRedirectUri = String.fromEnvironment(
    'MICROSOFT_REDIRECT_URI',
  );
  static const String _defineDeepLinkHost = String.fromEnvironment(
    'DEEP_LINK_HOST',
  );

  static String? _readConfig(String key, String compileTimeValue) {
    if (compileTimeValue.trim().isNotEmpty) {
      return compileTimeValue.trim();
    }
    if (!kReleaseMode) {
      try {
        if (dotenv.isInitialized) {
          final raw = dotenv.env[key];
          if (raw != null && raw.trim().isNotEmpty) {
            return raw.trim();
          }
        }
      } catch (_) {}
    }
    return null;
  }

  /// Default compiled production base URL fallback (override via `--dart-define=API_BASE_URL=...`).
  static const String defaultProductionBaseUrl = 'https://greyboard.runasp.net';

  /// Fast local development server health probe defaults (used by optional RemoteEndpointService).
  static const String healthEndpointPath = '/health';
  static const Duration bootstrapTimeout = Duration(seconds: 3);
  static const Duration localProbeTimeout = Duration(milliseconds: 1500);
  static const String localDesktopBaseUrl = 'http://localhost:5112';
  static const String localLoopbackBaseUrl = 'http://127.0.0.1:5112';
  static const String localAndroidEmulatorBaseUrl = 'http://10.0.2.2:5112';

  /// Whether `API_BASE_URL` was explicitly provided via `--dart-define` or `.env`.
  static bool get hasConfiguredBaseUrl =>
      _readConfig('API_BASE_URL', _defineApiBaseUrl) != null;

  static String get baseUrl {
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    final configured = _readConfig('API_BASE_URL', _defineApiBaseUrl);
    if (configured != null && configured.isNotEmpty) {
      final normalized = normalizeBaseUrl(configured);
      if (isAndroid &&
          (normalized.contains('localhost') ||
              normalized.contains('127.0.0.1'))) {
        return normalized
            .replaceAll('localhost', '10.0.2.2')
            .replaceAll('127.0.0.1', '10.0.2.2');
      }
      return normalized;
    }

    if (!kReleaseMode) {
      return isAndroid ? localAndroidEmulatorBaseUrl : localDesktopBaseUrl;
    }
    return defaultProductionBaseUrl;
  }

  /// Optional local development server URL from `--dart-define` or non-release `.env`.
  static String? get localBaseUrl {
    final raw = _readConfig('LOCAL_API_BASE_URL', _defineLocalApiBaseUrl);
    return raw == null ? null : normalizeBaseUrl(raw);
  }

  /// Optional gateway API key from `--dart-define` or non-release `.env`.
  static String? get apiKey {
    return _readConfig('API_KEY', _defineApiKey) ??
        _readConfig('SERVER_API_KEY', _defineServerApiKey);
  }

  /// Web/Server OAuth Client ID for Google Sign-In ID token minting.
  static String? get googleServerClientId =>
      _readConfig('GOOGLE_SERVER_CLIENT_ID', _defineGoogleServerClientId);

  /// Optional platform-specific Google OAuth Client ID (e.g. iOS).
  static String? get googleClientId =>
      _readConfig('GOOGLE_CLIENT_ID', _defineGoogleClientId);

  /// Microsoft Entra ID Application (Client) ID for OIDC PKCE login.
  static String? get microsoftClientId =>
      _readConfig('MICROSOFT_CLIENT_ID', _defineMicrosoftClientId);

  /// Microsoft Entra ID tenant (`common`, `organizations`, `consumers`, or GUID).
  static String get microsoftTenantId =>
      _readConfig('MICROSOFT_TENANT_ID', _defineMicrosoftTenantId) ?? 'common';

  /// OAuth custom-scheme redirect URI registered for `flutter_web_auth_2`.
  static String get microsoftRedirectUri =>
      _readConfig('MICROSOFT_REDIRECT_URI', _defineMicrosoftRedirectUri) ??
      'com.fcai.greyboard://auth';

  /// Verified App Links / Universal Links host for email action links.
  static String get deepLinkHost =>
      _readConfig('DEEP_LINK_HOST', _defineDeepLinkHost) ?? 'greyboard.com';

  /// Returns true if [host] is a loopback, emulator, or private RFC-1918 LAN host.
  static bool isPrivateOrLocalHost(String? host) {
    final normalized = host?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return false;
    if (normalized == 'localhost' ||
        normalized == '127.0.0.1' ||
        normalized == '10.0.2.2' ||
        normalized == '10.0.3.2') {
      return true;
    }
    final parts = normalized.split('.');
    if (parts.length != 4) return false;
    final a = int.tryParse(parts[0]);
    final b = int.tryParse(parts[1]);
    final c = int.tryParse(parts[2]);
    final d = int.tryParse(parts[3]);
    if (a == null || b == null || c == null || d == null) return false;
    if (a < 0 ||
        a > 255 ||
        b < 0 ||
        b > 255 ||
        c < 0 ||
        c > 255 ||
        d < 0 ||
        d > 255) {
      return false;
    }
    if (a == 10) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    if (a == 192 && b == 168) return true;
    return false;
  }

  /// Returns true if [url] points to a local development or private LAN host.
  static bool isLocalUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    return isPrivateOrLocalHost(uri?.host);
  }

  /// Normalizes an API base URL by trimming whitespace, trailing slashes, and trailing `/api`.
  static String normalizeBaseUrl(String url) {
    var normalized = url.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.endsWith(prefix)) {
      normalized = normalized.substring(0, normalized.length - prefix.length);
    }
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  // Timeout durations
  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // Correlation, Device & Gateway Headers
  static const String correlationIdHeader = 'X-Correlation-ID';
  static const String deviceIdHeader = 'X-Device-Id';
  static const String greyboardClientHeader = 'X-Greyboard-Client';
  static const String greyboardDeviceIdHeader = 'X-Greyboard-Device-Id';
  static const String greyboardDeviceNameHeader = 'X-Greyboard-Device-Name';
  static const String apiKeyHeader = 'X-Api-Key';

  // Greyboard API Prefix & Auth Endpoints
  static const String prefix = '/api';
  static const String login = '$prefix/auth/login';
  static const String loginExternal = '$prefix/auth/login/external';
  static const String register = '$prefix/auth/register';
  static const String confirmEmail = '$prefix/auth/confirm-email';
  static const String resendConfirmationEmail =
      '$prefix/auth/resend-confirmation-email';
  static const String refreshToken = '$prefix/auth/refresh-token';
  static const String forgotPassword = '$prefix/auth/forgot-password';
  static const String resetPassword = '$prefix/auth/reset-password';
  static const String logout = '$prefix/auth/logout';
  static const String userProfile = '$prefix/user/profile';
  static const String userProfilePicture = '$prefix/user/profile/picture';
  static const String changeEmail = '$prefix/user/change-email';
  static const String changePassword = '$prefix/user/change-password';
  static const String completeProfile = '$prefix/user/complete-profile';
  static const String confirmEmailChange = '$prefix/user/confirm-email-change';
  static const String courses = '$prefix/course';
  static const String enrolledCourses = '$prefix/course/enrolled';
  static const String archivedCourses = '$prefix/course/archived';
  static const String publicCourses = '$prefix/course/public';
  static const String joinCourse = '$prefix/course/join';

  static String courseById(String courseId) =>
      '$courses/${Uri.encodeComponent(courseId)}';

  static String archiveCourse(String courseId) =>
      '${courseById(courseId)}/archive';

  static String unarchiveCourse(String courseId) =>
      '${courseById(courseId)}/unarchive';

  static String leaveCourse(String courseId) =>
      '$courses/${Uri.encodeComponent(courseId)}/leave';

  static String courseAnnouncements(String courseId) =>
      '${courseById(courseId)}/announcements';

  static String courseAnnouncementById(
    String courseId,
    String announcementId,
  ) =>
      '${courseAnnouncements(courseId)}/${Uri.encodeComponent(announcementId)}';

  static String announcementAttachmentDownload(
    String courseId,
    String announcementId,
    String attachmentId,
  ) =>
      '${courseAnnouncementById(courseId, announcementId)}/attachments/${Uri.encodeComponent(attachmentId)}/download';

  static String announcementComments(String courseId, String announcementId) =>
      '${courseAnnouncementById(courseId, announcementId)}/comments';

  static String announcementCommentById(
    String courseId,
    String announcementId,
    String commentId,
  ) =>
      '${announcementComments(courseId, announcementId)}/${Uri.encodeComponent(commentId)}';

  static String pinAnnouncementComment(
    String courseId,
    String announcementId,
    String commentId,
  ) => '${announcementCommentById(courseId, announcementId, commentId)}/pin';

  static String unpinAnnouncementComment(
    String courseId,
    String announcementId,
    String commentId,
  ) => '${announcementCommentById(courseId, announcementId, commentId)}/unpin';

  static String courseModules(String courseId) =>
      '${courseById(courseId)}/modules';

  static String courseModulesWithContent(String courseId) =>
      '${courseModules(courseId)}/with-content';

  static String courseModuleById(String courseId, String moduleId) =>
      '${courseModules(courseId)}/${Uri.encodeComponent(moduleId)}';

  static String reorderCourseModules(String courseId) =>
      '${courseModules(courseId)}/reorder';

  static String moduleMaterials(String courseId, String moduleId) =>
      '${courseModuleById(courseId, moduleId)}/content';

  static String moduleMaterialById(
    String courseId,
    String moduleId,
    String materialId,
  ) =>
      '${moduleMaterials(courseId, moduleId)}/${Uri.encodeComponent(materialId)}';

  static String moduleMaterialDownload(
    String courseId,
    String moduleId,
    String materialId, {
    bool inlineView = false,
  }) =>
      '${moduleMaterialById(courseId, moduleId, materialId)}/download?mode=${inlineView ? 'view' : 'download'}';

  static String moduleMaterialRestrictions(
    String courseId,
    String moduleId,
    String materialId,
  ) => '${moduleMaterialById(courseId, moduleId, materialId)}/restrictions';

  static String reorderModuleMaterials(String courseId, String moduleId) =>
      '${moduleMaterials(courseId, moduleId)}/reorder';

  static String courseEnrollments(String courseId) =>
      '${courseById(courseId)}/enrollments';

  static String resetStudentDevice(String courseId, String studentUserId) =>
      '${courseEnrollments(courseId)}/${Uri.encodeComponent(studentUserId)}/reset-device';

  static String courseWaitingList(String courseId) =>
      '${courseById(courseId)}/waiting-list';

  static String respondToEnrollment(String courseId) =>
      '${courseEnrollments(courseId)}/respond';

  static String respondToEnrollmentsBulk(String courseId) =>
      '${courseEnrollments(courseId)}/respond-bulk';

  static String manageEnrollment(String courseId) =>
      '${courseEnrollments(courseId)}/manage';

  static String courseAttendance(String courseId) =>
      '${courseById(courseId)}/attendance';

  static String generateAttendanceQr(String courseId) =>
      '${courseAttendance(courseId)}/generate';

  static String scanAttendanceQr(String courseId) =>
      '${courseAttendance(courseId)}/scan';

  static String attendanceById(String courseId, String attendanceId) =>
      '${courseAttendance(courseId)}/${Uri.encodeComponent(attendanceId)}';

  static String attendanceAddStudent(String courseId, String attendanceId) =>
      '${attendanceById(courseId, attendanceId)}/students';

  static String attendanceScans(String courseId, String attendanceId) =>
      '${attendanceById(courseId, attendanceId)}/scans';

  static String attendanceScanById(
    String courseId,
    String attendanceId,
    String scanId,
  ) =>
      '${attendanceScans(courseId, attendanceId)}/${Uri.encodeComponent(scanId)}';

  static String publishAttendanceGrades(String courseId, String attendanceId) =>
      '${courseById(courseId)}/grades/attendance/${Uri.encodeComponent(attendanceId)}/publish';

  static String courseGradebook(String courseId) =>
      '${courseById(courseId)}/gradebook';

  static String gradebookDownload(String courseId) =>
      '${courseGradebook(courseId)}/download';

  static String gradebookExternalGrades(String courseId) =>
      '${courseGradebook(courseId)}/external-grades';

  static String gradebookReorder(String courseId) =>
      '${courseGradebook(courseId)}/grade-items/reorder';

  static String gradebookTotalPoints(String courseId, String gradeItemId) =>
      '${courseGradebook(courseId)}/grade-items/${Uri.encodeComponent(gradeItemId)}/total-points';

  static String gradebookAssignStudentGrade(
    String courseId,
    String gradeItemId,
    String studentUserId,
  ) =>
      '${courseGradebook(courseId)}/grade-items/${Uri.encodeComponent(gradeItemId)}/students/${Uri.encodeComponent(studentUserId)}/grade';

  static String courseCalendar(String courseId) =>
      '${courseById(courseId)}/calendar';

  static String courseCalendarEventById(String courseId, String eventId) =>
      '${courseCalendar(courseId)}/${Uri.encodeComponent(eventId)}';

  static String courseAssignments(String courseId) =>
      '${courseById(courseId)}/assignments';

  static String courseAssignmentById(String courseId, String assignmentId) =>
      '${courseAssignments(courseId)}/${Uri.encodeComponent(assignmentId)}';

  static String assignmentAttachmentDownload(
    String courseId,
    String assignmentId,
    String attachmentId,
  ) =>
      '${courseAssignmentById(courseId, assignmentId)}/attachments/${Uri.encodeComponent(attachmentId)}/download';

  static String assignmentSubmissions(String courseId, String assignmentId) =>
      '${courseAssignmentById(courseId, assignmentId)}/submissions';

  static String assignmentMySubmission(String courseId, String assignmentId) =>
      '${assignmentSubmissions(courseId, assignmentId)}/me';

  static String assignmentSubmissionById(
    String courseId,
    String assignmentId,
    String submissionId,
  ) =>
      '${assignmentSubmissions(courseId, assignmentId)}/${Uri.encodeComponent(submissionId)}';

  static String assignmentSubmissionAttachmentDownload(
    String courseId,
    String assignmentId,
    String submissionId,
    String attachmentId,
  ) =>
      '${assignmentSubmissionById(courseId, assignmentId, submissionId)}/attachments/${Uri.encodeComponent(attachmentId)}/download';

  static String assignmentPlagiarismReport(
    String courseId,
    String assignmentId,
    String submissionId,
  ) =>
      '${assignmentSubmissionById(courseId, assignmentId, submissionId)}/plagiarism-report';

  static String assignmentPlagiarismStatus(
    String courseId,
    String assignmentId,
    String submissionId,
  ) =>
      '${assignmentSubmissionById(courseId, assignmentId, submissionId)}/plagiarism-status';

  static String gradeAssignmentSubmission(
    String courseId,
    String assignmentId,
    String submissionId,
  ) =>
      '${courseById(courseId)}/grades/assignment/${Uri.encodeComponent(assignmentId)}/submissions/${Uri.encodeComponent(submissionId)}/grade';

  static String publishAssignmentGrades(String courseId, String assignmentId) =>
      '${courseById(courseId)}/grades/assignment/${Uri.encodeComponent(assignmentId)}/publish';

  static String courseQuizzes(String courseId) =>
      '$prefix/courses/${Uri.encodeComponent(courseId)}/quizzes';

  static String courseQuizById(String courseId, String quizId) =>
      '${courseQuizzes(courseId)}/${Uri.encodeComponent(quizId)}';

  static String submitQuiz(String courseId, String quizId) =>
      '${courseQuizById(courseId, quizId)}/submit';

  static String quizSubmissions(String courseId, String quizId) =>
      '${courseQuizById(courseId, quizId)}/submissions';

  static String quizSubmissionById(
    String courseId,
    String quizId,
    String submissionId,
  ) =>
      '${quizSubmissions(courseId, quizId)}/${Uri.encodeComponent(submissionId)}';

  static String quizCheatingReport(
    String courseId,
    String quizId,
    String submissionId,
  ) => '${quizSubmissionById(courseId, quizId, submissionId)}/report';

  static String quizViolationCaptures(
    String courseId,
    String quizId, {
    String? submissionId,
  }) {
    final base = '${courseQuizById(courseId, quizId)}/violation-captures';
    final sub = submissionId?.trim();
    if (sub == null || sub.isEmpty) return base;
    return '$base?submissionId=${Uri.encodeQueryComponent(sub)}';
  }

  static String quizViolationCaptureFile(
    String courseId,
    String quizId,
    String fileName,
  ) =>
      '${courseQuizById(courseId, quizId)}/violation-captures/${Uri.encodeComponent(fileName)}';

  static String gradeQuizQuestionAnswer(
    String courseId,
    String quizId,
    String submissionId,
    String answerId,
  ) =>
      '${courseById(courseId)}/quiz/${Uri.encodeComponent(quizId)}/submissions/${Uri.encodeComponent(submissionId)}/answers/${Uri.encodeComponent(answerId)}/grade';

  static String gradeQuizSubmission(
    String courseId,
    String quizId,
    String submissionId,
  ) =>
      '${courseById(courseId)}/grades/quiz/${Uri.encodeComponent(quizId)}/submissions/${Uri.encodeComponent(submissionId)}/grade';

  static String publishQuizGrades(String courseId, String quizId) =>
      '${courseById(courseId)}/grades/quiz/${Uri.encodeComponent(quizId)}/publish';

  static String courseLiveSessions(String courseId) =>
      '$prefix/courses/${Uri.encodeComponent(courseId)}/live-sessions';

  static String liveSessionById(String courseId, String sessionId) =>
      '${courseLiveSessions(courseId)}/${Uri.encodeComponent(sessionId)}';

  static String startLiveSession(String courseId, String sessionId) =>
      '${liveSessionById(courseId, sessionId)}/start';

  static String endLiveSession(String courseId, String sessionId) =>
      '${liveSessionById(courseId, sessionId)}/end';

  static String joinLiveSession(String courseId, String sessionId) =>
      '${liveSessionById(courseId, sessionId)}/join';

  static String liveSessionViolations(String courseId, String sessionId) =>
      '${liveSessionById(courseId, sessionId)}/violations';

  static const String personalCalendar = '$prefix/calendar';
  static const String personalCalendarEvents = '$personalCalendar/events';

  static String personalCalendarEventById(String eventId) =>
      '$personalCalendarEvents/${Uri.encodeComponent(eventId)}';

  static String notificationsTop(int top) => '$prefix/notifications/$top';

  static String notificationMarkRead(String notificationId) =>
      '$prefix/notifications/${Uri.encodeComponent(notificationId)}/read';

  static const String notificationsMarkAllRead =
      '$prefix/notifications/read-all';

  static const String notificationDeviceTokens =
      '$prefix/notifications/device-tokens';

  static const String notificationDeviceTokensUnregister =
      '$prefix/notifications/device-tokens/unregister';

  /// Resolves a potentially relative media/asset path against [baseUrl].
  static String? resolveImageUrl(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final trimmed = url.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleanPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$baseUrl$cleanPath';
  }
}
