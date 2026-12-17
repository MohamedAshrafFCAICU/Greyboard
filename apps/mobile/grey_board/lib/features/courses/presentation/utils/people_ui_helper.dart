import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../data/datasources/course_people_remote_data_source.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/course_member.dart';
import '../bloc/course_people_state.dart';

/// Pure presentation permission gates, filtering, initials, and localized
/// feedback helpers for Course People.
class PeopleUiHelper {
  const PeopleUiHelper._();

  static bool canViewPeople(CourseDetail course) =>
      course.userRole == CourseUserRole.creator ||
      course.userRole == CourseUserRole.instructor;

  static bool canManageStudents(CourseDetail course) =>
      !course.isArchived && canViewPeople(course);

  static bool canManageInstructors(CourseDetail course) =>
      !course.isArchived && course.userRole == CourseUserRole.creator;

  static bool canPromoteToInstructor(CourseDetail course) =>
      !course.isArchived && course.userRole == CourseUserRole.creator;

  static bool canManageWaitlist(CourseDetail course) =>
      !course.isArchived && course.allowWaitlist && canViewPeople(course);

  static String formatBoundDeviceLabel(
    CourseMember member,
    AppLocalizations l10n,
  ) {
    final name = member.boundDeviceName?.trim() ?? '';
    final platform = member.boundDevicePlatform?.trim() ?? '';
    if (name.isNotEmpty && platform.isNotEmpty) {
      return '$name ($platform)';
    }
    if (name.isNotEmpty) return name;
    if (platform.isNotEmpty) return platform;
    return l10n.peopleBoundDeviceUnknown;
  }

  static String initialsFor(String firstName, String lastName, String email) {
    final f = firstName.trim();
    final l = lastName.trim();
    if (f.isNotEmpty && l.isNotEmpty) {
      return '${f[0]}${l[0]}'.toUpperCase();
    }
    if (f.isNotEmpty) return f[0].toUpperCase();
    if (l.isNotEmpty) return l[0].toUpperCase();
    final e = email.trim();
    return e.isNotEmpty ? e[0].toUpperCase() : '';
  }

  static List<CourseMember> filterMembers(
    List<CourseMember> members,
    String query,
  ) {
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return members;
    return members
        .where((m) {
          final id = m.studentIdInCourse?.toLowerCase() ?? '';
          return m.fullName.toLowerCase().contains(clean) ||
              m.email.toLowerCase().contains(clean) ||
              id.contains(clean);
        })
        .toList(growable: false);
  }

  static List<WaitingListRequest> filterRequests(
    List<WaitingListRequest> requests,
    String query,
  ) {
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return requests;
    return requests
        .where((r) {
          final id = r.studentIdInCourse?.toLowerCase() ?? '';
          return r.fullName.toLowerCase().contains(clean) ||
              r.email.toLowerCase().contains(clean) ||
              id.contains(clean);
        })
        .toList(growable: false);
  }

  static String? mutationSuccessToast(
    CoursePeopleState state,
    AppLocalizations l10n,
  ) {
    final mutation = state.lastMutation;
    if (mutation == null) return null;
    switch (mutation) {
      case CoursePeopleMutationKind.accepted:
        return l10n.peopleAcceptedToast;
      case CoursePeopleMutationKind.rejected:
        return l10n.peopleRejectedToast;
      case CoursePeopleMutationKind.promoted:
        return l10n.peoplePromotedToast;
      case CoursePeopleMutationKind.removed:
        return l10n.peopleRemovedToast;
      case CoursePeopleMutationKind.deviceReset:
        return l10n.peopleResetDeviceSuccessToast;
      case CoursePeopleMutationKind.bulkResponded:
        final bulk = state.lastBulkResult;
        if (bulk == null) return null;
        if (bulk.rejectedDueToCapacityCount > 0 && bulk.acceptedCount > 0) {
          return l10n.peopleBulkAcceptedPartialToast(
            bulk.acceptedCount,
            bulk.rejectedDueToCapacityCount,
          );
        }
        if (bulk.rejectedDueToCapacityCount > 0 && bulk.acceptedCount == 0) {
          return l10n.peopleBulkRejectedCapacityOnlyToast(
            bulk.rejectedDueToCapacityCount,
          );
        }
        if (bulk.acceptedCount > 0) {
          return l10n.peopleBulkAcceptedToast(bulk.acceptedCount);
        }
        return l10n.peopleBulkRejectedToast(bulk.rejectedCount);
    }
  }

  static String resolveActionError(
    CoursePeopleState state,
    AppLocalizations l10n,
  ) {
    final code = state.actionErrorCode;
    if (code == CoursePeopleRemoteDataSourceImpl.courseFullCode) {
      return l10n.peopleCourseFullError;
    }
    if (code == CoursePeopleRemoteDataSourceImpl.creatorOnlyActionCode) {
      return l10n.peopleCreatorOnlyActionError;
    }
    if (code == CoursePeopleRemoteDataSourceImpl.alreadyInstructorCode) {
      return l10n.peopleAlreadyInstructorError;
    }
    if (code == CoursePeopleRemoteDataSourceImpl.enrollmentNotPendingCode ||
        code == CoursePeopleRemoteDataSourceImpl.enrollmentDeletedCode ||
        code == CoursePeopleRemoteDataSourceImpl.enrollmentNotFoundCode) {
      return l10n.peopleEnrollmentNotPendingError;
    }
    if (code == CoursePeopleRemoteDataSourceImpl.waitlistDisabledCode) {
      return l10n.peopleWaitlistDisabledError;
    }
    if (code == CoursePeopleRemoteDataSourceImpl.notAStudentCode) {
      return l10n.peopleNotAStudentError;
    }
    final restriction = l10n.courseRestrictionErrorMessage(code);
    if (restriction != null) return restriction;
    return state.actionError ?? l10n.unexpectedError;
  }
}
