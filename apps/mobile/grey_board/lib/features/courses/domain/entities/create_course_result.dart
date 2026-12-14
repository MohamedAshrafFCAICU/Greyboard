import 'package:equatable/equatable.dart';

/// Pure-Dart result returned after creating a course (`POST /api/course`).
class CreateCourseResult extends Equatable {
  final String courseId;
  final String courseName;
  final String generatedCode;

  const CreateCourseResult({
    required this.courseId,
    required this.courseName,
    required this.generatedCode,
  });

  @override
  List<Object?> get props => [courseId, courseName, generatedCode];
}
