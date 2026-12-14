import 'package:equatable/equatable.dart';

import '../../domain/entities/course_summary.dart';

sealed class CoursesEvent extends Equatable {
  const CoursesEvent();

  @override
  List<Object?> get props => [];
}

final class CoursesLoadRequested extends CoursesEvent {
  final bool forceRefresh;

  const CoursesLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

final class CoursesSearchChanged extends CoursesEvent {
  final String query;

  const CoursesSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

final class CoursesUpdatedFromStream extends CoursesEvent {
  final List<CourseSummary> courses;

  const CoursesUpdatedFromStream(this.courses);

  @override
  List<Object?> get props => [courses];
}

final class CoursesFeedbackCleared extends CoursesEvent {
  const CoursesFeedbackCleared();
}
