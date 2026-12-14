import 'package:equatable/equatable.dart';

import 'course_enums.dart';

/// Pure-Dart input contract for `POST /api/course/join`.
class JoinCourseInput extends Equatable {
  final String? generatedCode;
  final String? courseId;
  final String? studentIdInCourse;

  const JoinCourseInput({
    this.generatedCode,
    this.courseId,
    this.studentIdInCourse,
  });

  JoinCourseInput copyWith({
    String? generatedCode,
    String? courseId,
    String? studentIdInCourse,
  }) {
    return JoinCourseInput(
      generatedCode: generatedCode ?? this.generatedCode,
      courseId: courseId ?? this.courseId,
      studentIdInCourse: studentIdInCourse ?? this.studentIdInCourse,
    );
  }

  @override
  List<Object?> get props => [generatedCode, courseId, studentIdInCourse];
}

/// Pure-Dart result returned by `POST /api/course/join`.
class JoinCourseResult extends Equatable {
  final String courseId;
  final String courseName;
  final JoinCourseStatus status;
  final String? studentIdInCourse;
  final String? message;

  const JoinCourseResult({
    required this.courseId,
    required this.courseName,
    required this.status,
    this.studentIdInCourse,
    this.message,
  });

  bool get isWaitlisted => status == JoinCourseStatus.waitlisted;

  @override
  List<Object?> get props => [
    courseId,
    courseName,
    status,
    studentIdInCourse,
    message,
  ];
}
