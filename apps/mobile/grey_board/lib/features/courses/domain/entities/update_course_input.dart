import 'package:equatable/equatable.dart';

import 'course_enums.dart';
import 'cover_image_upload_input.dart';

/// Pure-Dart input contract for `PUT /api/course/{id}`.
class UpdateCourseInput extends Equatable {
  final String courseId;
  final String courseName;
  final String? courseCode;
  final String? description;
  final int? maxStudents;
  final String? specifiedDomain;
  final String? coursePolicy;
  final String? gradingPolicy;
  final StudentIdGenerationType idGenType;
  final bool allowWaitlist;
  final bool allowDownloads;
  final bool restrictToSingleDevice;
  final CourseVisibility visibility;
  final CoverImageUploadInput? coverImage;
  final String? coverImageUrl;
  final String? existingCoverImageUrl;
  final bool removeCoverImage;

  const UpdateCourseInput({
    required this.courseId,
    required this.courseName,
    this.courseCode,
    this.description,
    this.maxStudents,
    this.specifiedDomain,
    this.coursePolicy,
    this.gradingPolicy,
    this.idGenType = StudentIdGenerationType.manual,
    this.allowWaitlist = false,
    this.allowDownloads = false,
    this.restrictToSingleDevice = false,
    this.visibility = CourseVisibility.private,
    this.coverImage,
    this.coverImageUrl,
    this.existingCoverImageUrl,
    this.removeCoverImage = false,
  });

  @override
  List<Object?> get props => [
    courseId,
    courseName,
    courseCode,
    description,
    maxStudents,
    specifiedDomain,
    coursePolicy,
    gradingPolicy,
    idGenType,
    allowWaitlist,
    allowDownloads,
    restrictToSingleDevice,
    visibility,
    coverImage,
    coverImageUrl,
    existingCoverImageUrl,
    removeCoverImage,
  ];
}
