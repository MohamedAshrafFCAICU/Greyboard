import 'package:equatable/equatable.dart';

import '../../domain/entities/course_gradebook.dart';
import '../../domain/entities/course_grades_inputs.dart';
import 'course_grades_state.dart';

abstract class CourseGradesEvent extends Equatable {
  const CourseGradesEvent();

  @override
  List<Object?> get props => const [];
}

class CourseGradesLoadRequested extends CourseGradesEvent {
  final bool isStudentView;
  final bool forceRefresh;

  const CourseGradesLoadRequested({
    required this.isStudentView,
    this.forceRefresh = false,
  });

  @override
  List<Object?> get props => [isStudentView, forceRefresh];
}

class CourseGradesViewModeChanged extends CourseGradesEvent {
  final GradesViewMode viewMode;

  const CourseGradesViewModeChanged(this.viewMode);

  @override
  List<Object?> get props => [viewMode];
}

class CourseGradesSearchChanged extends CourseGradesEvent {
  final String query;

  const CourseGradesSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

class CourseGradesExpansionToggled extends CourseGradesEvent {
  final String id;

  const CourseGradesExpansionToggled(this.id);

  @override
  List<Object?> get props => [id];
}

class CourseGradesAssignScoreRequested extends CourseGradesEvent {
  final AssignStudentGradeInput input;

  const CourseGradesAssignScoreRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseGradesUpdateTotalPointsRequested extends CourseGradesEvent {
  final UpdateGradeItemTotalPointsInput input;

  const CourseGradesUpdateTotalPointsRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseGradesReorderRequested extends CourseGradesEvent {
  final ReorderGradeItemsInput input;

  const CourseGradesReorderRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseGradesImportExternalRequested extends CourseGradesEvent {
  final ImportExternalGradesInput input;

  const CourseGradesImportExternalRequested(this.input);

  @override
  List<Object?> get props => [input];
}

class CourseGradesDownloadRequested extends CourseGradesEvent {
  const CourseGradesDownloadRequested();
}

class CourseGradesExportCleared extends CourseGradesEvent {
  const CourseGradesExportCleared();
}

class CourseGradesUpdatedFromStream extends CourseGradesEvent {
  final CourseGradebookSnapshot snapshot;

  const CourseGradesUpdatedFromStream(this.snapshot);

  @override
  List<Object?> get props => [snapshot];
}

class CourseGradesRemovedFromStream extends CourseGradesEvent {
  const CourseGradesRemovedFromStream();
}

class CourseGradesFeedbackCleared extends CourseGradesEvent {
  const CourseGradesFeedbackCleared();
}
