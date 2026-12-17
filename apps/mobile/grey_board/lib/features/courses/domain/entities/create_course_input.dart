import 'package:equatable/equatable.dart';

import 'course_enums.dart';
import 'cover_image_upload_input.dart';

/// Pure-Dart input contract for `POST /api/course`.
class CreateCourseInput extends Equatable {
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
  final String? coverImageUrl;
  final CoverImageUploadInput? coverImage;

  const CreateCourseInput({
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
    this.coverImageUrl,
    this.coverImage,
  });

  @override
  List<Object?> get props => [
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
    coverImageUrl,
    coverImage,
  ];
}
