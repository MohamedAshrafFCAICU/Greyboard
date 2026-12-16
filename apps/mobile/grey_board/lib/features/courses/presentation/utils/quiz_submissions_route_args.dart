import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';

/// Optional route `extra` payload carrying pre-loaded metadata for `0ms` header
/// hydration when navigating from [QuizzesTabContent] to [QuizSubmissionsScreen].
class QuizSubmissionsRouteArgs {
  final CourseDetail course;
  final CourseQuiz quiz;

  const QuizSubmissionsRouteArgs({required this.course, required this.quiz});
}
