import '../../domain/entities/create_course_result.dart';

/// Wire DTO for `POST /api/course` (`CreateCourseResponse`).
class CreateCourseResultModel {
  final String courseId;
  final String courseName;
  final String generatedCode;

  const CreateCourseResultModel({
    required this.courseId,
    required this.courseName,
    required this.generatedCode,
  });

  factory CreateCourseResultModel.fromJson(Map<String, dynamic> json) {
    return CreateCourseResultModel(
      courseId: (json['courseId'] ?? json['CourseId'] ?? '').toString().trim(),
      courseName: (json['courseName'] ?? json['CourseName'] ?? '')
          .toString()
          .trim(),
      generatedCode:
          (json['generatedCode'] ??
                  json['GeneratedCode'] ??
                  json['joinCode'] ??
                  json['JoinCode'] ??
                  '')
              .toString()
              .trim(),
    );
  }

  CreateCourseResult toEntity() {
    return CreateCourseResult(
      courseId: courseId,
      courseName: courseName,
      generatedCode: generatedCode,
    );
  }
}
