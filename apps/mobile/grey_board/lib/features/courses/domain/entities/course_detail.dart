import 'package:equatable/equatable.dart';

import 'course_enums.dart';

/// Pure-Dart domain entity representing a single course workspace's full
/// details (`GetCourseResponse`), augmented with local archive/idGenType state.
class CourseDetail extends Equatable {
  final String courseId;
  final String courseName;
  final String? courseCode;
  final String? description;
  final String? coverImageUrl;
  final int? maxStudents;
  final String? specifiedDomain;
  final String generatedCode;
  final String? coursePolicy;
  final String? gradingPolicy;
  final int numberOfStudentsEnrolled;
  final bool allowWaitlist;
  final CourseVisibility visibility;
  final CourseUserRole userRole;
  final String? studentIdInCourse;
  final StudentIdGenerationType? idGenType;
  final bool isArchived;
  final bool allowDeviceDownload;
  final bool preventRecording;
  final bool restrictToSingleDevice;

  const CourseDetail({
    required this.courseId,
    required this.courseName,
    this.courseCode,
    this.description,
    this.coverImageUrl,
    this.maxStudents,
    this.specifiedDomain,
    required this.generatedCode,
    this.coursePolicy,
    this.gradingPolicy,
    required this.numberOfStudentsEnrolled,
    required this.allowWaitlist,
    required this.visibility,
    required this.userRole,
    this.studentIdInCourse,
    this.idGenType,
    this.isArchived = false,
    this.allowDeviceDownload = false,
    this.preventRecording = false,
    this.restrictToSingleDevice = false,
  });

  bool get isCreator => userRole == CourseUserRole.creator;

  bool get isInstructorOrCreator =>
      userRole == CourseUserRole.creator ||
      userRole == CourseUserRole.instructor;

  CourseDetail copyWith({
    String? courseId,
    String? courseName,
    String? courseCode,
    String? description,
    String? coverImageUrl,
    int? maxStudents,
    String? specifiedDomain,
    String? generatedCode,
    String? coursePolicy,
    String? gradingPolicy,
    int? numberOfStudentsEnrolled,
    bool? allowWaitlist,
    CourseVisibility? visibility,
    CourseUserRole? userRole,
    String? studentIdInCourse,
    StudentIdGenerationType? idGenType,
    bool? isArchived,
    bool? allowDeviceDownload,
    bool? preventRecording,
    bool? restrictToSingleDevice,
  }) {
    return CourseDetail(
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
      description: description ?? this.description,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      maxStudents: maxStudents ?? this.maxStudents,
      specifiedDomain: specifiedDomain ?? this.specifiedDomain,
      generatedCode: generatedCode ?? this.generatedCode,
      coursePolicy: coursePolicy ?? this.coursePolicy,
      gradingPolicy: gradingPolicy ?? this.gradingPolicy,
      numberOfStudentsEnrolled:
          numberOfStudentsEnrolled ?? this.numberOfStudentsEnrolled,
      allowWaitlist: allowWaitlist ?? this.allowWaitlist,
      visibility: visibility ?? this.visibility,
      userRole: userRole ?? this.userRole,
      studentIdInCourse: studentIdInCourse ?? this.studentIdInCourse,
      idGenType: idGenType ?? this.idGenType,
      isArchived: isArchived ?? this.isArchived,
      allowDeviceDownload: allowDeviceDownload ?? this.allowDeviceDownload,
      preventRecording: preventRecording ?? this.preventRecording,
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
    maxStudents,
    specifiedDomain,
    generatedCode,
    coursePolicy,
    gradingPolicy,
    numberOfStudentsEnrolled,
    allowWaitlist,
    visibility,
    userRole,
    studentIdInCourse,
    idGenType,
    isArchived,
    allowDeviceDownload,
    preventRecording,
    restrictToSingleDevice,
  ];
}
