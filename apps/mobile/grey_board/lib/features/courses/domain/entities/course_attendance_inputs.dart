import 'package:equatable/equatable.dart';

class GenerateAttendanceQrInput extends Equatable {
  final String courseId;
  final String topicName;
  final int durationInMinutes;
  final int? expectedNumberOfStudents;
  final double? points;

  const GenerateAttendanceQrInput({
    required this.courseId,
    required this.topicName,
    required this.durationInMinutes,
    this.expectedNumberOfStudents,
    this.points,
  });

  @override
  List<Object?> get props => [
    courseId,
    topicName,
    durationInMinutes,
    expectedNumberOfStudents,
    points,
  ];
}

class AddStudentAttendanceInput extends Equatable {
  final String courseId;
  final String attendanceId;
  final String studentIdInCourse;

  const AddStudentAttendanceInput({
    required this.courseId,
    required this.attendanceId,
    required this.studentIdInCourse,
  });

  @override
  List<Object?> get props => [courseId, attendanceId, studentIdInCourse];
}

class RemoveAttendanceScanInput extends Equatable {
  final String courseId;
  final String attendanceId;
  final String scanId;

  const RemoveAttendanceScanInput({
    required this.courseId,
    required this.attendanceId,
    required this.scanId,
  });

  @override
  List<Object?> get props => [courseId, attendanceId, scanId];
}

class DeleteAttendanceTopicInput extends Equatable {
  final String courseId;
  final String attendanceId;

  const DeleteAttendanceTopicInput({
    required this.courseId,
    required this.attendanceId,
  });

  @override
  List<Object?> get props => [courseId, attendanceId];
}

class PublishAttendanceGradesInput extends Equatable {
  final String courseId;
  final String attendanceId;

  const PublishAttendanceGradesInput({
    required this.courseId,
    required this.attendanceId,
  });

  @override
  List<Object?> get props => [courseId, attendanceId];
}

class ScanAttendanceCodeInput extends Equatable {
  final String courseId;
  final String code;

  const ScanAttendanceCodeInput({required this.courseId, required this.code});

  @override
  List<Object?> get props => [courseId, code];
}
