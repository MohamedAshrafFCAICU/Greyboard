import 'package:equatable/equatable.dart';

import '../../domain/entities/course_assignment_inputs.dart';
import '../../domain/repositories/i_course_assignments_repository.dart';

enum ClassworkSegment { assignments, quizzes }

sealed class ClassworkEvent extends Equatable {
  const ClassworkEvent();

  @override
  List<Object?> get props => const [];
}

class ClassworkLoadRequested extends ClassworkEvent {
  final bool forceRefresh;

  const ClassworkLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class ClassworkSegmentChanged extends ClassworkEvent {
  final ClassworkSegment segment;

  const ClassworkSegmentChanged(this.segment);

  @override
  List<Object?> get props => [segment];
}

class ClassworkAssignmentExpansionToggled extends ClassworkEvent {
  final String assignmentId;
  final bool isStudentView;

  const ClassworkAssignmentExpansionToggled(
    this.assignmentId, {
    required this.isStudentView,
  });

  @override
  List<Object?> get props => [assignmentId, isStudentView];
}

class ClassworkPrepareEditRequested extends ClassworkEvent {
  final String assignmentId;

  const ClassworkPrepareEditRequested(this.assignmentId);

  @override
  List<Object?> get props => [assignmentId];
}

class ClassworkEditPromptConsumed extends ClassworkEvent {
  const ClassworkEditPromptConsumed();
}

class ClassworkCreateAssignmentRequested extends ClassworkEvent {
  final CreateAssignmentInput input;

  const ClassworkCreateAssignmentRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class ClassworkUpdateAssignmentRequested extends ClassworkEvent {
  final UpdateAssignmentInput input;

  const ClassworkUpdateAssignmentRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class ClassworkDeleteAssignmentRequested extends ClassworkEvent {
  final String assignmentId;

  const ClassworkDeleteAssignmentRequested(this.assignmentId);

  @override
  List<Object?> get props => [assignmentId];
}

class ClassworkMySubmissionRequested extends ClassworkEvent {
  final String assignmentId;

  const ClassworkMySubmissionRequested(this.assignmentId);

  @override
  List<Object?> get props => [assignmentId];
}

class ClassworkSubmitAssignmentRequested extends ClassworkEvent {
  final SubmitAssignmentInput input;

  const ClassworkSubmitAssignmentRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class ClassworkDeleteMySubmissionRequested extends ClassworkEvent {
  final String assignmentId;

  const ClassworkDeleteMySubmissionRequested(this.assignmentId);

  @override
  List<Object?> get props => [assignmentId];
}

class ClassworkAssignmentsUpdatedFromStream extends ClassworkEvent {
  final CourseAssignmentsCacheUpdate update;

  const ClassworkAssignmentsUpdatedFromStream(this.update);

  @override
  List<Object?> get props => [update];
}

class ClassworkCourseRemovedFromStream extends ClassworkEvent {
  const ClassworkCourseRemovedFromStream();
}

class ClassworkFeedbackCleared extends ClassworkEvent {
  const ClassworkFeedbackCleared();
}
