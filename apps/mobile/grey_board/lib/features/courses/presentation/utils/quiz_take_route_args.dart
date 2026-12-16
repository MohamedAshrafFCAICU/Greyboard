import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';

/// Optional route extras passed when opening [QuizTakeScreen].
class QuizTakeRouteArgs {
  final CourseDetail? course;
  final CourseQuiz? quiz;
  final String? launchToken;

  const QuizTakeRouteArgs({this.course, this.quiz, this.launchToken});
}
