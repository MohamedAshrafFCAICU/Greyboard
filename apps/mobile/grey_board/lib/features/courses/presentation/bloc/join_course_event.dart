import 'package:equatable/equatable.dart';

import '../../domain/entities/course_summary.dart';

sealed class JoinCourseEvent extends Equatable {
  const JoinCourseEvent();

  @override
  List<Object?> get props => [];
}

final class JoinPublicCatalogLoadRequested extends JoinCourseEvent {
  const JoinPublicCatalogLoadRequested();
}

final class JoinPublicCatalogLoadMoreRequested extends JoinCourseEvent {
  const JoinPublicCatalogLoadMoreRequested();
}

final class JoinPublicCatalogSearchChanged extends JoinCourseEvent {
  final String query;

  const JoinPublicCatalogSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

final class JoinByCodeSubmitted extends JoinCourseEvent {
  final String code;

  const JoinByCodeSubmitted(this.code);

  @override
  List<Object?> get props => [code];
}

final class JoinPublicCourseRequested extends JoinCourseEvent {
  final CourseSummary course;

  const JoinPublicCourseRequested(this.course);

  @override
  List<Object?> get props => [course];
}

final class JoinStudentIdSubmitted extends JoinCourseEvent {
  final String studentId;

  const JoinStudentIdSubmitted(this.studentId);

  @override
  List<Object?> get props => [studentId];
}

final class JoinEntryCodeSubmitted extends JoinCourseEvent {
  final String code;

  const JoinEntryCodeSubmitted(this.code);

  @override
  List<Object?> get props => [code];
}

final class JoinStudentIdPromptDismissed extends JoinCourseEvent {
  const JoinStudentIdPromptDismissed();
}

final class JoinEntryCodePromptDismissed extends JoinCourseEvent {
  const JoinEntryCodePromptDismissed();
}

final class JoinFeedbackCleared extends JoinCourseEvent {
  const JoinFeedbackCleared();
}
