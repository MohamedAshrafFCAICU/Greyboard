import '../../domain/entities/course_enums.dart';
import '../../domain/entities/join_course_result.dart';

/// Wire DTO for `POST /api/course/join` (`JoinCourseResponse`).
class JoinCourseResultModel {
  final String courseId;
  final String courseName;
  final JoinCourseStatus status;
  final String? studentIdInCourse;
  final String? message;

  const JoinCourseResultModel({
    required this.courseId,
    required this.courseName,
    required this.status,
    this.studentIdInCourse,
    this.message,
  });

  factory JoinCourseResultModel.fromJson(
    Map<String, dynamic> json, {
    String? envelopeMessage,
  }) {
    final rawStatus = (json['status'] ?? json['Status'])?.toString();
    final rawStudentId =
        (json['studentIdInCourse'] ?? json['StudentIdInCourse'])
            ?.toString()
            .trim();
    return JoinCourseResultModel(
      courseId: (json['courseId'] ?? json['CourseId'] ?? '').toString().trim(),
      courseName: (json['courseName'] ?? json['CourseName'] ?? '')
          .toString()
          .trim(),
      status: JoinCourseStatus.fromWire(rawStatus ?? envelopeMessage),
      studentIdInCourse: (rawStudentId == null || rawStudentId.isEmpty)
          ? null
          : rawStudentId,
      message: envelopeMessage,
    );
  }

  JoinCourseResult toEntity() {
    return JoinCourseResult(
      courseId: courseId,
      courseName: courseName,
      status: status,
      studentIdInCourse: studentIdInCourse,
      message: message,
    );
  }
}
