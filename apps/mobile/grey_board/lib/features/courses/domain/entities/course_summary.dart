import 'package:equatable/equatable.dart';

import 'course_enums.dart';

/// Pure-Dart domain entity representing an active, archived, or public course
/// summary card (`CourseListItemResponse`).
class CourseSummary extends Equatable {
  final String courseId;
  final String courseName;
  final String? courseCode;
  final String? description;
  final String? coverImageUrl;
  final int numberOfStudentsEnrolled;
  final String creatorName;
  final CourseUserRole? userRole;
  final DateTime? enrollmentDate;
  final StudentIdGenerationType? idGenType;
  final bool isArchived;
  final bool allowDeviceDownload;
  final bool restrictToSingleDevice;

  const CourseSummary({
    required this.courseId,
    required this.courseName,
    this.courseCode,
    this.description,
    this.coverImageUrl,
    required this.numberOfStudentsEnrolled,
    required this.creatorName,
    this.userRole,
    this.enrollmentDate,
    this.idGenType,
    this.isArchived = false,
    this.allowDeviceDownload = false,
    this.restrictToSingleDevice = false,
  });

  CourseSummary copyWith({
    String? courseId,
    String? courseName,
    String? courseCode,
    String? description,
    String? coverImageUrl,
    int? numberOfStudentsEnrolled,
    String? creatorName,
    CourseUserRole? userRole,
    DateTime? enrollmentDate,
    StudentIdGenerationType? idGenType,
    bool? isArchived,
    bool? allowDeviceDownload,
    bool? restrictToSingleDevice,
  }) {
    return CourseSummary(
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
      description: description ?? this.description,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      numberOfStudentsEnrolled:
          numberOfStudentsEnrolled ?? this.numberOfStudentsEnrolled,
      creatorName: creatorName ?? this.creatorName,
      userRole: userRole ?? this.userRole,
      enrollmentDate: enrollmentDate ?? this.enrollmentDate,
      idGenType: idGenType ?? this.idGenType,
      isArchived: isArchived ?? this.isArchived,
      allowDeviceDownload: allowDeviceDownload ?? this.allowDeviceDownload,
      restrictToSingleDevice:
          restrictToSingleDevice ?? this.restrictToSingleDevice,
    );
  }

  @override
  List<Object?> get props => [
    courseId,
    courseName,
    courseCode,
    description,
    coverImageUrl,
    numberOfStudentsEnrolled,
    creatorName,
    userRole,
    enrollmentDate,
    idGenType,
    isArchived,
    allowDeviceDownload,
    restrictToSingleDevice,
  ];
}
