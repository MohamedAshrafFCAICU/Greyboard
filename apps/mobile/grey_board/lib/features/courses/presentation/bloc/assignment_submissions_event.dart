import 'package:equatable/equatable.dart';

import '../../domain/entities/course_assignment.dart';

enum SubmissionFilter { all, graded, pending, flagged }

sealed class AssignmentSubmissionsEvent extends Equatable {
  const AssignmentSubmissionsEvent();

  @override
  List<Object?> get props => const [];
}

class AssignmentSubmissionsStarted extends AssignmentSubmissionsEvent {
  final bool forceRefresh;

  const AssignmentSubmissionsStarted({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class AssignmentSubmissionsSearchChanged extends AssignmentSubmissionsEvent {
  final String query;

  const AssignmentSubmissionsSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class AssignmentSubmissionsFilterChanged extends AssignmentSubmissionsEvent {
  final SubmissionFilter filter;

  const AssignmentSubmissionsFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

class AssignmentSubmissionDetailRequested extends AssignmentSubmissionsEvent {
  final String submissionId;

  const AssignmentSubmissionDetailRequested(this.submissionId);

  @override
  List<Object?> get props => [submissionId];
}

class AssignmentSubmissionDetailCleared extends AssignmentSubmissionsEvent {
  const AssignmentSubmissionDetailCleared();
}

class AssignmentSubmissionGradeSubmitted extends AssignmentSubmissionsEvent {
  final String submissionId;
  final double score;

  const AssignmentSubmissionGradeSubmitted({
    required this.submissionId,
    required this.score,
  });

  @override
  List<Object?> get props => [submissionId, score];
}

class AssignmentGradesPublishRequested extends AssignmentSubmissionsEvent {
  const AssignmentGradesPublishRequested();
}

class AssignmentPlagiarismReportRequested extends AssignmentSubmissionsEvent {
  final String submissionId;
  final bool forceRefresh;

  const AssignmentPlagiarismReportRequested(
    this.submissionId, {
    this.forceRefresh = false,
  });

  @override
  List<Object?> get props => [submissionId, forceRefresh];
}

class AssignmentPlagiarismReportCleared extends AssignmentSubmissionsEvent {
  const AssignmentPlagiarismReportCleared();
}

class AssignmentPlagiarismStatusToggled extends AssignmentSubmissionsEvent {
  final String submissionId;
  final bool isCheated;

  const AssignmentPlagiarismStatusToggled({
    required this.submissionId,
    required this.isCheated,
  });

  @override
  List<Object?> get props => [submissionId, isCheated];
}

class AssignmentSubmissionsSyncedFromStream extends AssignmentSubmissionsEvent {
  final CourseAssignment? updatedAssignment;

  const AssignmentSubmissionsSyncedFromStream(this.updatedAssignment);

  @override
  List<Object?> get props => [updatedAssignment];
}

class AssignmentSubmissionsCourseRemovedFromStream
    extends AssignmentSubmissionsEvent {
  const AssignmentSubmissionsCourseRemovedFromStream();
}

class AssignmentSubmissionsFeedbackCleared extends AssignmentSubmissionsEvent {
  const AssignmentSubmissionsFeedbackCleared();
}
