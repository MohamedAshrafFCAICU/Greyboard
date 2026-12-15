import 'dart:convert';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../data/datasources/course_attendance_remote_data_source.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_enums.dart';
import '../bloc/course_attendance_state.dart';

/// Pure presentation permission gates, formatters, and localized error
/// resolution helpers for Course Attendance.
class AttendanceUiHelper {
  const AttendanceUiHelper._();

  static const int maxTopicNameLength = 256;
  static const int maxDurationMinutes = 1440;
  static const double minPoints = 0.01;
  static const double maxPoints = 100.0;
  static const int attendanceCodeLength = 8;

  static final RegExp studentIdPattern = RegExp(r'^[a-zA-Z0-9-]+$');
  static final RegExp attendanceCodePattern = RegExp(r'^[A-Za-z0-9]{8}$');

  /// Extracts a normalized 8-character attendance code from a raw QR payload,
  /// supporting plain codes, JSON envelopes, and URL query/path segments.
  static String? extractAttendanceCode(String? rawValue) {
    final trimmed = rawValue?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (attendanceCodePattern.hasMatch(trimmed)) return trimmed.toUpperCase();
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          for (final k in const [
            'code',
            'qrCode',
            'generatedCode',
            'attendanceCode',
          ]) {
            final v = decoded[k]?.toString().trim() ?? '';
            if (attendanceCodePattern.hasMatch(v)) return v.toUpperCase();
          }
        }
      } on FormatException {
        // Fall through to URI check.
      }
    }
    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final candidates = [
        for (final k in const ['code', 'qr', 'qrCode', 'attendanceCode'])
          uri.queryParameters[k] ?? '',
        ...uri.pathSegments.reversed,
      ];
      for (final c in candidates) {
        final clean = c.trim();
        if (attendanceCodePattern.hasMatch(clean)) return clean.toUpperCase();
      }
    }
    return null;
  }

  static bool isStudentView(CourseDetail course) =>
      course.userRole == CourseUserRole.student;

  static bool canManageAttendance(CourseDetail course) =>
      !course.isArchived && course.isInstructorOrCreator;

  static bool canCheckIn(CourseDetail course) =>
      !course.isArchived && course.userRole == CourseUserRole.student;

  static String formatPoints(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  static String formatCountdown(Duration remaining) {
    final safeSeconds = remaining.inSeconds < 0 ? 0 : remaining.inSeconds;
    final hours = safeSeconds ~/ 3600;
    final minutes = (safeSeconds % 3600) ~/ 60;
    final seconds = safeSeconds % 60;
    String pad(int n) => n.toString().padLeft(2, '0');
    final formatted = hours > 0
        ? '${pad(hours)}:${pad(minutes)}:${pad(seconds)}'
        : '${pad(minutes)}:${pad(seconds)}';
    return '\u2066$formatted\u2069';
  }

  static String initialsForName(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  static String? mutationSuccessToast(
    CourseAttendanceMutationKind? mutation,
    AppLocalizations l10n,
  ) {
    if (mutation == null) return null;
    return switch (mutation) {
      CourseAttendanceMutationKind.qrGenerated => null,
      CourseAttendanceMutationKind.studentAdded => null,
      CourseAttendanceMutationKind.scanRemoved =>
        l10n.attendanceScanRemovedToast,
      CourseAttendanceMutationKind.topicDeleted =>
        l10n.attendanceTopicDeletedToast,
      CourseAttendanceMutationKind.gradesPublished =>
        l10n.attendanceGradesPublishedToast,
      CourseAttendanceMutationKind.checkedIn => null,
    };
  }

  static String resolveError(
    String? errorCode,
    String? fallbackMessage,
    AppLocalizations l10n,
  ) {
    return switch (errorCode) {
      CourseAttendanceRemoteDataSourceImpl.pointsRequiredCode =>
        l10n.attendanceErrorPointsRequired,
      CourseAttendanceRemoteDataSourceImpl.noQrCodeCode =>
        l10n.attendanceErrorNoQrCode,
      CourseAttendanceRemoteDataSourceImpl.alreadyAttendedCode =>
        l10n.attendanceErrorAlreadyAttended,
      CourseAttendanceRemoteDataSourceImpl.alreadyScannedCode =>
        l10n.attendanceErrorAlreadyScanned,
      CourseAttendanceRemoteDataSourceImpl.invalidQrCodeCode =>
        l10n.attendanceErrorInvalidQrCode,
      CourseAttendanceRemoteDataSourceImpl.qrCodeExpiredCode =>
        l10n.attendanceErrorQrExpired,
      CourseAttendanceRemoteDataSourceImpl.qrCodeCapacityReachedCode =>
        l10n.attendanceErrorQrCapacityReached,
      CourseAttendanceRemoteDataSourceImpl.studentNotFoundCode =>
        l10n.attendanceErrorStudentNotFound,
      CourseAttendanceRemoteDataSourceImpl.attendanceDeletedCode =>
        l10n.attendanceErrorTopicDeleted,
      CourseAttendanceRemoteDataSourceImpl.scanNotRelatedCode =>
        l10n.attendanceErrorScanNotRelated,
      CourseAttendanceRemoteDataSourceImpl.alreadyPublishedCode =>
        l10n.attendanceErrorAlreadyPublished,
      _ =>
        (fallbackMessage != null && fallbackMessage.trim().isNotEmpty)
            ? fallbackMessage
            : l10n.unexpectedError,
    };
  }
}
