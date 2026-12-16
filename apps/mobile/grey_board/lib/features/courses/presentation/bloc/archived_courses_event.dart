import 'package:equatable/equatable.dart';

import '../../domain/entities/course_summary.dart';

sealed class ArchivedCoursesEvent extends Equatable {
  const ArchivedCoursesEvent();

  @override
  List<Object?> get props => [];
}

final class ArchivedCoursesLoadRequested extends ArchivedCoursesEvent {
  final bool forceRefresh;

  const ArchivedCoursesLoadRequested({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

final class ArchivedCoursesSearchChanged extends ArchivedCoursesEvent {
  final String query;

  const ArchivedCoursesSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

final class ArchivedCoursesUpdatedFromStream extends ArchivedCoursesEvent {
  final List<CourseSummary> courses;

  const ArchivedCoursesUpdatedFromStream(this.courses);

  @override
  List<Object?> get props => [courses];
}

final class ArchivedCoursesUnarchiveRequested extends ArchivedCoursesEvent {
  final String courseId;

  const ArchivedCoursesUnarchiveRequested(this.courseId);

  @override
  List<Object?> get props => [courseId];
}

final class ArchivedCoursesFeedbackCleared extends ArchivedCoursesEvent {
  const ArchivedCoursesFeedbackCleared();
}
