import '../../domain/entities/course_member.dart';
import '../models/course_member_model.dart';

/// Pure in-place snapshot transformation helpers for [CoursePeopleRepositoryImpl].
class CoursePeopleCacheHelper {
  const CoursePeopleCacheHelper._();

  static CoursePeopleSnapshot buildFromPayload({
    required String courseId,
    required CourseEnrollmentsPayloadModel payload,
    required List<WaitingListRequest> pendingRequests,
  }) {
    final instructors = <CourseMember>[];
    final students = <CourseMember>[];
    for (final m in payload.enrollments) {
      final entity = m.toEntity();
      if (entity.role == CourseMemberRole.instructor) {
        instructors.add(entity);
      } else {
        students.add(entity);
      }
    }
    return CoursePeopleSnapshot(
      courseId: courseId,
      numberOfStudents: payload.numberOfStudents,
      instructors: instructors,
      students: students,
      pendingRequests: pendingRequests,
    );
  }

  static CoursePeopleSnapshot applySingleAcceptOptimistic({
    required CoursePeopleSnapshot current,
    required String targetUserId,
    required WaitingListRequest? matchedPending,
    required List<WaitingListRequest> remainingPending,
    required int nextCount,
  }) {
    final nextStudents = List<CourseMember>.of(current.students)
      ..removeWhere((s) => s.userId == targetUserId);
    if (matchedPending != null) {
      nextStudents.add(matchedPending.toAcceptedStudent());
    }
    return current.copyWith(
      numberOfStudents: nextCount,
      students: nextStudents,
      pendingRequests: remainingPending,
    );
  }

  static ({CoursePeopleSnapshot snapshot, bool wasStudent, int nextCount})
  applyRemoveMember({
    required CoursePeopleSnapshot current,
    required String targetUserId,
  }) {
    final wasStudent = current.students.any((s) => s.userId == targetUserId);
    final nextInstructors = current.instructors
        .where((i) => i.userId != targetUserId)
        .toList(growable: false);
    final nextStudents = current.students
        .where((s) => s.userId != targetUserId)
        .toList(growable: false);
    final nextCount = wasStudent
        ? (current.numberOfStudents > 0 ? current.numberOfStudents - 1 : 0)
        : current.numberOfStudents;
    return (
      snapshot: current.copyWith(
        numberOfStudents: nextCount,
        instructors: nextInstructors,
        students: nextStudents,
      ),
      wasStudent: wasStudent,
      nextCount: nextCount,
    );
  }

  static ({CoursePeopleSnapshot snapshot, int nextCount})
  applyPromoteToInstructor({
    required CoursePeopleSnapshot current,
    required String targetUserId,
  }) {
    final promotedTarget = current.students
        .where((s) => s.userId == targetUserId)
        .firstOrNull;
    final nextStudents = current.students
        .where((s) => s.userId != targetUserId)
        .toList(growable: false);
    final nextInstructors = List<CourseMember>.of(current.instructors);
    if (promotedTarget != null) {
      nextInstructors
        ..removeWhere((i) => i.userId == targetUserId)
        ..add(promotedTarget.copyWith(role: CourseMemberRole.instructor));
    }
    final nextCount = current.numberOfStudents > 0
        ? current.numberOfStudents - 1
        : 0;
    return (
      snapshot: current.copyWith(
        numberOfStudents: nextCount,
        instructors: nextInstructors,
        students: nextStudents,
      ),
      nextCount: nextCount,
    );
  }

  static CoursePeopleSnapshot applyResetStudentDevice({
    required CoursePeopleSnapshot current,
    required String targetUserId,
  }) {
    final nextStudents = current.students
        .map(
          (student) => student.userId == targetUserId
              ? student.clearedBoundDevice()
              : student,
        )
        .toList(growable: false);
    return current.copyWith(students: nextStudents);
  }
}
