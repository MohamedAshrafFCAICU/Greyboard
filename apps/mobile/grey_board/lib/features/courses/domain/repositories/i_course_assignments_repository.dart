import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../entities/assignment_submission.dart';
import '../entities/course_assignment.dart';
import '../entities/course_assignment_inputs.dart';

/// 0ms synchronous cache snapshot for Course Assignments & Student Submissions.
class CourseAssignmentsCacheSnapshot extends Equatable {
  final List<CourseAssignment> assignments;
  final Map<String, StudentAssignmentSubmission?> mySubmissionsByAssignmentId;
  final bool isHydrated;

  const CourseAssignmentsCacheSnapshot({
    required this.assignments,
    this.mySubmissionsByAssignmentId =
        const <String, StudentAssignmentSubmission?>{},
    required this.isHydrated,
  });

  @override
  List<Object?> get props => [
    assignments,
    mySubmissionsByAssignmentId,
    isHydrated,
  ];
}

/// Broadcast cache update emitted whenever a course's assignments or
/// student submission snapshots mutate in place.
class CourseAssignmentsCacheUpdate extends Equatable {
  final String courseId;
  final List<CourseAssignment> assignments;
  final Map<String, StudentAssignmentSubmission?> mySubmissionsByAssignmentId;

  const CourseAssignmentsCacheUpdate({
    required this.courseId,
    required this.assignments,
    this.mySubmissionsByAssignmentId =
        const <String, StudentAssignmentSubmission?>{},
  });

  @override
  List<Object?> get props => [
    courseId,
    assignments,
    mySubmissionsByAssignmentId,
  ];
}

/// Pure-Dart repository contract for Course Assignments & Student Submissions.
abstract class ICourseAssignmentsRepository {
  CourseAssignmentsCacheSnapshot? getCachedAssignmentsSync(String courseId);

  List<AssignmentSubmissionListItem>? getCachedAssignmentSubmissionsSync(
    String courseId,
    String assignmentId,
  );

  InstructorSubmissionDetail? getCachedSubmissionDetailSync(
    String courseId,
    String assignmentId,
    String submissionId,
  );

  PlagiarismReport? getCachedPlagiarismReportSync(
    String courseId,
    String assignmentId,
    String submissionId,
  );

  Stream<CourseAssignmentsCacheUpdate> get assignmentsUpdates;

  Stream<String> get courseRemovedEvents;

  void resetHydration();

  Future<Either<Failure, List<CourseAssignment>>> getAssignments(
    String courseId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, CourseAssignment>> getAssignmentDetail(
    String courseId,
    String assignmentId,
  );

  Future<Either<Failure, CourseAssignment>> createAssignment(
    CreateAssignmentInput input,
  );

  Future<Either<Failure, CourseAssignment>> updateAssignment(
    UpdateAssignmentInput input,
  );

  Future<Either<Failure, Unit>> deleteAssignment(
    String courseId,
    String assignmentId,
  );

  Future<Either<Failure, StudentAssignmentSubmission?>> getMySubmission(
    String courseId,
    String assignmentId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, StudentAssignmentSubmission>> submitAssignment(
    SubmitAssignmentInput input,
  );

  Future<Either<Failure, Unit>> deleteMySubmission(
    String courseId,
    String assignmentId,
  );

  Future<Either<Failure, List<AssignmentSubmissionListItem>>>
  getAssignmentSubmissions(
    String courseId,
    String assignmentId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, InstructorSubmissionDetail>>
  getInstructorSubmissionDetail(
    String courseId,
    String assignmentId,
    String submissionId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, Unit>> gradeSubmission(
    GradeAssignmentSubmissionInput input,
  );

  Future<Either<Failure, Unit>> publishGrades(
    String courseId,
    String assignmentId,
  );

  Future<Either<Failure, PlagiarismReport>> getPlagiarismReport(
    String courseId,
    String assignmentId,
    String submissionId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, Unit>> updatePlagiarismStatus(
    UpdatePlagiarismStatusInput input,
  );
}
