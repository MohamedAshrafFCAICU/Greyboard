import 'package:material_ui/material_ui.dart' show IconData;

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../data/datasources/course_grades_remote_data_source.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_gradebook.dart';
import '../bloc/course_grades_state.dart';

/// Pure presentation helpers, formatters, and error mappers for Course Grades.
class GradesUiHelper {
  const GradesUiHelper._();

  static bool isStudentView(CourseDetail course) =>
      !course.isInstructorOrCreator;

  static bool canManageGrades(CourseDetail course) =>
      course.isInstructorOrCreator && !course.isArchived;

  static bool canExportGrades(CourseDetail course) =>
      course.isInstructorOrCreator;

  static String formatNumber(double value) {
    final rounded = (value * 100).round() / 100;
    if ((rounded - rounded.roundToDouble()).abs() < 0.001) {
      return rounded.round().toString();
    }
    final oneDecimal = (rounded * 10).round() / 10;
    if ((rounded - oneDecimal).abs() < 0.001) {
      return rounded.toStringAsFixed(1);
    }
    return rounded.toStringAsFixed(2);
  }

  static String formatPercent(double value) {
    final clamped = value.isFinite ? value : 0.0;
    return clamped.toStringAsFixed(1);
  }

  static String initialsFor(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static AppStatusBadgeVariant percentageVariant(double percentage) {
    if (percentage >= 80.0) return AppStatusBadgeVariant.success;
    if (percentage >= 60.0) return AppStatusBadgeVariant.warning;
    return AppStatusBadgeVariant.danger;
  }

  static AppStatusBadgeVariant scoreVariant(double? score, double totalPoints) {
    if (score == null) return AppStatusBadgeVariant.neutral;
    if (totalPoints <= 0) return AppStatusBadgeVariant.info;
    return percentageVariant((score / totalPoints) * 100.0);
  }

  static IconData iconForType(GradeItemType type) {
    return switch (type) {
      GradeItemType.assignment => AppIcons.classwork,
      GradeItemType.quiz => AppIcons.quiz,
      GradeItemType.attendance => AppIcons.attendance,
      GradeItemType.external => AppIcons.importExcel,
    };
  }

  static String localizedTypeLabel(GradeItemType type, AppLocalizations l10n) {
    return switch (type) {
      GradeItemType.assignment => l10n.gradesTypeAssignment,
      GradeItemType.quiz => l10n.gradesTypeQuiz,
      GradeItemType.attendance => l10n.gradesTypeAttendance,
      GradeItemType.external => l10n.gradesTypeExternal,
    };
  }

  static List<StudentGradeRow> filterStudents(
    List<StudentGradeRow> students,
    String query,
  ) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return students;
    return students
        .where((s) {
          final nameMatch = s.fullName.toLowerCase().contains(trimmed);
          final idMatch =
              s.studentIdInCourse?.toLowerCase().contains(trimmed) ?? false;
          return nameMatch || idMatch;
        })
        .toList(growable: false);
  }

  static String? mutationSuccessToast(
    CourseGradesMutationKind? kind,
    AppLocalizations l10n,
  ) {
    return switch (kind) {
      CourseGradesMutationKind.scoreAssigned => l10n.gradesScoreSavedToast,
      CourseGradesMutationKind.totalPointsUpdated =>
        l10n.gradesTotalPointsUpdatedToast,
      CourseGradesMutationKind.itemsReordered => l10n.gradesReorderedToast,
      CourseGradesMutationKind.externalGradesImported =>
        l10n.gradesImportSuccessToast,
      null => null,
    };
  }

  static String resolveError(
    String? errorCode,
    String? fallbackMessage,
    AppLocalizations l10n,
  ) {
    final normalized = errorCode?.trim().toUpperCase();
    return switch (normalized) {
      CourseGradesRemoteDataSourceImpl.instructorOnlyCode =>
        l10n.gradesErrorInstructorOnly,
      CourseGradesRemoteDataSourceImpl.gradeItemNotFoundCode =>
        l10n.gradesErrorItemNotFound,
      CourseGradesRemoteDataSourceImpl.scoreExceedsTotalPointsCode =>
        l10n.gradesErrorScoreExceedsTotal,
      CourseGradesRemoteDataSourceImpl.studentNotEnrolledCode =>
        l10n.gradesErrorStudentNotEnrolled,
      CourseGradesRemoteDataSourceImpl.duplicateGradeItemIdsCode =>
        l10n.gradesErrorDuplicateOrder,
      CourseGradesRemoteDataSourceImpl.gradeItemNotInCourseCode =>
        l10n.gradesErrorItemNotInCourse,
      CourseGradesRemoteDataSourceImpl.invalidExcelFormatCode =>
        l10n.gradesErrorInvalidExcel,
      CourseGradesRemoteDataSourceImpl.studentNotFoundCode =>
        l10n.gradesErrorStudentNotFound,
      CourseGradesRemoteDataSourceImpl.invalidScoreCode =>
        l10n.gradesErrorInvalidScore,
      CourseGradesRemoteDataSourceImpl.negativeScoreCode =>
        l10n.gradesErrorNegativeScore,
      _ =>
        (fallbackMessage != null && fallbackMessage.trim().isNotEmpty)
            ? fallbackMessage
            : l10n.unexpectedError,
    };
  }
}
