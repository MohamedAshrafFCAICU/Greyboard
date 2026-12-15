import 'package:equatable/equatable.dart';

/// A single student's recorded check-in inside an [AttendanceTopic].
class AttendanceScan extends Equatable {
  final String scanId;
  final String studentUserId;
  final String? studentIdInCourse;
  final String studentFullName;

  const AttendanceScan({
    required this.scanId,
    required this.studentUserId,
    this.studentIdInCourse,
    required this.studentFullName,
  });

  AttendanceScan copyWith({
    String? scanId,
    String? studentUserId,
    String? studentIdInCourse,
    String? studentFullName,
  }) {
    return AttendanceScan(
      scanId: scanId ?? this.scanId,
      studentUserId: studentUserId ?? this.studentUserId,
      studentIdInCourse: studentIdInCourse ?? this.studentIdInCourse,
      studentFullName: studentFullName ?? this.studentFullName,
    );
  }

  @override
  List<Object?> get props => [
    scanId,
    studentUserId,
    studentIdInCourse,
    studentFullName,
  ];
}

/// Instructor/Creator view of an attendance topic and its recorded scans.
class AttendanceTopic extends Equatable {
  final String id;
  final String topicName;
  final int totalNumberOfAttendedStudents;
  final double totalPoints;
  final bool isPublished;
  final List<AttendanceScan> scans;

  const AttendanceTopic({
    required this.id,
    required this.topicName,
    required this.totalNumberOfAttendedStudents,
    required this.totalPoints,
    this.isPublished = false,
    this.scans = const <AttendanceScan>[],
  });

  AttendanceTopic copyWith({
    String? id,
    String? topicName,
    int? totalNumberOfAttendedStudents,
    double? totalPoints,
    bool? isPublished,
    List<AttendanceScan>? scans,
  }) {
    return AttendanceTopic(
      id: id ?? this.id,
      topicName: topicName ?? this.topicName,
      totalNumberOfAttendedStudents:
          totalNumberOfAttendedStudents ?? this.totalNumberOfAttendedStudents,
      totalPoints: totalPoints ?? this.totalPoints,
      isPublished: isPublished ?? this.isPublished,
      scans: scans ?? this.scans,
    );
  }

  @override
  List<Object?> get props => [
    id,
    topicName,
    totalNumberOfAttendedStudents,
    totalPoints,
    isPublished,
    scans,
  ];
}

/// Student view of a published attendance grade item for the active user only.
class StudentAttendanceRecord extends Equatable {
  final String attendanceId;
  final String gradeItemId;
  final String topicName;
  final double totalPoints;
  final double? score;
  final bool hasAttended;

  const StudentAttendanceRecord({
    required this.attendanceId,
    required this.gradeItemId,
    required this.topicName,
    required this.totalPoints,
    this.score,
    required this.hasAttended,
  });

  @override
  List<Object?> get props => [
    attendanceId,
    gradeItemId,
    topicName,
    totalPoints,
    score,
    hasAttended,
  ];
}

/// Tier-1 memory-only active QR session returned by `POST .../attendance/generate`.
///
/// Never persisted to Hive (`course_attendance_box`).
class GeneratedAttendanceQr extends Equatable {
  final String qrCodeId;
  final String generatedCode;
  final DateTime expiresAtUtc;
  final int durationInMinutes;
  final String attendanceId;
  final String topicName;

  const GeneratedAttendanceQr({
    required this.qrCodeId,
    required this.generatedCode,
    required this.expiresAtUtc,
    required this.durationInMinutes,
    required this.attendanceId,
    required this.topicName,
  });

  @override
  List<Object?> get props => [
    qrCodeId,
    generatedCode,
    expiresAtUtc,
    durationInMinutes,
    attendanceId,
    topicName,
  ];
}

/// Role-scoped Tier-2 attendance history snapshot cached in `course_attendance_box`.
class CourseAttendanceSnapshot extends Equatable {
  final String courseId;
  final bool isStudentView;
  final List<AttendanceTopic> topics;
  final List<StudentAttendanceRecord> studentRecords;

  const CourseAttendanceSnapshot({
    required this.courseId,
    required this.isStudentView,
    this.topics = const <AttendanceTopic>[],
    this.studentRecords = const <StudentAttendanceRecord>[],
  });

  int get badgeCount => isStudentView ? studentRecords.length : topics.length;

  CourseAttendanceSnapshot copyWith({
    String? courseId,
    bool? isStudentView,
    List<AttendanceTopic>? topics,
    List<StudentAttendanceRecord>? studentRecords,
  }) {
    return CourseAttendanceSnapshot(
      courseId: courseId ?? this.courseId,
      isStudentView: isStudentView ?? this.isStudentView,
      topics: topics ?? this.topics,
      studentRecords: studentRecords ?? this.studentRecords,
    );
  }

  @override
  List<Object?> get props => [courseId, isStudentView, topics, studentRecords];
}

/// 0ms synchronous cache envelope for `CourseAttendanceBloc` initial seeding.
class CourseAttendanceCacheSnapshot extends Equatable {
  final CourseAttendanceSnapshot snapshot;
  final bool isHydrated;

  const CourseAttendanceCacheSnapshot({
    required this.snapshot,
    required this.isHydrated,
  });

  @override
  List<Object?> get props => [snapshot, isHydrated];
}
