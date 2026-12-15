import 'package:equatable/equatable.dart';

import '../../domain/entities/course_attendance.dart';
import '../../domain/entities/course_attendance_inputs.dart';

abstract class CourseAttendanceEvent extends Equatable {
  const CourseAttendanceEvent();

  @override
  List<Object?> get props => [];
}

class CourseAttendanceLoadRequested extends CourseAttendanceEvent {
  final bool isStudentView;
  final bool forceRefresh;

  const CourseAttendanceLoadRequested({
    required this.isStudentView,
    this.forceRefresh = false,
  });

  @override
  List<Object?> get props => [isStudentView, forceRefresh];
}

class CourseAttendanceTopicExpansionToggled extends CourseAttendanceEvent {
  final String topicId;

  const CourseAttendanceTopicExpansionToggled(this.topicId);

  @override
  List<Object?> get props => [topicId];
}

class CourseAttendanceGenerateQrRequested extends CourseAttendanceEvent {
  final GenerateAttendanceQrInput input;

  const CourseAttendanceGenerateQrRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseAttendanceAddStudentRequested extends CourseAttendanceEvent {
  final AddStudentAttendanceInput input;

  const CourseAttendanceAddStudentRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseAttendanceRemoveScanRequested extends CourseAttendanceEvent {
  final RemoveAttendanceScanInput input;

  const CourseAttendanceRemoveScanRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseAttendanceDeleteTopicRequested extends CourseAttendanceEvent {
  final DeleteAttendanceTopicInput input;

  const CourseAttendanceDeleteTopicRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseAttendancePublishGradesRequested extends CourseAttendanceEvent {
  final PublishAttendanceGradesInput input;

  const CourseAttendancePublishGradesRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseAttendanceScanCodeRequested extends CourseAttendanceEvent {
  final ScanAttendanceCodeInput input;

  const CourseAttendanceScanCodeRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseAttendanceActiveQrCleared extends CourseAttendanceEvent {
  const CourseAttendanceActiveQrCleared();
}

class CourseAttendanceUpdatedFromStream extends CourseAttendanceEvent {
  final CourseAttendanceSnapshot snapshot;

  const CourseAttendanceUpdatedFromStream(this.snapshot);

  @override
  List<Object?> get props => [snapshot];
}

class CourseAttendanceRemovedFromStream extends CourseAttendanceEvent {
  const CourseAttendanceRemovedFromStream();
}

class CourseAttendanceFeedbackCleared extends CourseAttendanceEvent {
  const CourseAttendanceFeedbackCleared();
}
