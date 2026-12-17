import '../../../../core/utils/localized_field_resolver.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_enums.dart';

/// Wire DTO and local Hive JSON serializer for [CourseDetail] (`GetCourseResponse`).
class CourseDetailModel {
  static const int schemaVersion = 1;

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

  const CourseDetailModel({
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

  factory CourseDetailModel.fromJson(
    Map<String, dynamic> json, {
    bool isArabic = false,
    bool isArchivedOverride = false,
    StudentIdGenerationType? idGenTypeOverride,
  }) {
    final resolvedName = LocalizedFieldResolver.resolve(
      json,
      'courseName',
      isArabic: isArabic,
    );
    final resolvedDescription = LocalizedFieldResolver.resolve(
      json,
      'description',
      isArabic: isArabic,
    );
    final resolvedPolicy = LocalizedFieldResolver.resolve(
      json,
      'coursePolicy',
      isArabic: isArabic,
    );
    final resolvedGrading = LocalizedFieldResolver.resolve(
      json,
      'gradingPolicy',
      isArabic: isArabic,
    );

    final rawEnrolled =
        json['numberOfStudentsEnrolled'] ?? json['NumberOfStudentsEnrolled'];
    final enrolledCount = _parseInt(rawEnrolled) ?? 0;

    final rawMax = json['maxStudents'] ?? json['MaxStudents'];
    final parsedMax = _parseInt(rawMax);

    final rawArchived = json['isArchived'] ?? json['IsArchived'];
    final rawStatus = json['status'] ?? json['Status'];
    final parsedArchived = rawArchived != null
        ? _parseBool(rawArchived, fallback: isArchivedOverride)
        : (rawStatus != null
              ? isArchivedStatus(rawStatus)
              : isArchivedOverride);

    final parsedIdGen =
        StudentIdGenerationType.fromWire(
          json['idGenType'] ?? json['IdGenType'],
        ) ??
        idGenTypeOverride;

    final rawAllowDownloads =
        json['allowDownloads'] ??
        json['AllowDownloads'] ??
        json['allowDeviceDownload'];
    final parsedAllowDownloads = _parseBool(rawAllowDownloads, fallback: false);

    return CourseDetailModel(
      courseId: (json['courseId'] ?? json['CourseId'] ?? '').toString().trim(),
      courseName: resolvedName,
      courseCode: _nullableString(json['courseCode'] ?? json['CourseCode']),
      description: resolvedDescription.isEmpty ? null : resolvedDescription,
      coverImageUrl: _nullableString(
        json['coverImageUrl'] ?? json['CoverImageUrl'],
      ),
      maxStudents: (parsedMax != null && parsedMax > 0) ? parsedMax : null,
      specifiedDomain: _nullableString(
        json['specifiedDomain'] ?? json['SpecifiedDomain'],
      ),
      generatedCode: (json['generatedCode'] ?? json['GeneratedCode'] ?? '')
          .toString()
          .trim(),
      coursePolicy: resolvedPolicy.isEmpty ? null : resolvedPolicy,
      gradingPolicy: resolvedGrading.isEmpty ? null : resolvedGrading,
      numberOfStudentsEnrolled: enrolledCount < 0 ? 0 : enrolledCount,
      allowWaitlist: _parseBool(
        json['allowWaitlist'] ?? json['AllowWaitlist'],
        fallback: false,
      ),
      visibility: CourseVisibility.fromWire(
        json['visibility'] ?? json['Visibility'],
      ),
      userRole:
          CourseUserRole.fromWire(
            (json['userRole'] ?? json['UserRole'])?.toString(),
          ) ??
          CourseUserRole.student,
      studentIdInCourse: _nullableString(
        json['studentIdInCourse'] ?? json['StudentIdInCourse'],
      ),
      idGenType: parsedIdGen,
      isArchived: parsedArchived,
      allowDeviceDownload: parsedAllowDownloads,
      preventRecording: _parseBool(
        json['preventRecording'] ?? json['PreventRecording'],
        fallback: false,
      ),
      restrictToSingleDevice: _parseBool(
        json['restrictToSingleDevice'] ?? json['RestrictToSingleDevice'],
        fallback: false,
      ),
    );
  }

  static CourseDetailModel? fromLocalJson(Map<String, dynamic> json) {
    final version = json['_schemaVersion'];
    if (version != schemaVersion) return null;
    final model = CourseDetailModel.fromJson(json);
    if (model.courseId.isEmpty) return null;
    return model;
  }

  Map<String, dynamic> toLocalJson() {
    return <String, dynamic>{
      '_schemaVersion': schemaVersion,
      'courseId': courseId,
      'courseName': courseName,
      'courseCode': courseCode,
      'description': description,
      'coverImageUrl': coverImageUrl,
      'maxStudents': maxStudents,
      'specifiedDomain': specifiedDomain,
      'generatedCode': generatedCode,
      'coursePolicy': coursePolicy,
      'gradingPolicy': gradingPolicy,
      'numberOfStudentsEnrolled': numberOfStudentsEnrolled,
      'allowWaitlist': allowWaitlist,
      'visibility': visibility.wireValue,
      'userRole': userRole.name,
      'studentIdInCourse': studentIdInCourse,
      'idGenType': idGenType?.wireValue,
      'isArchived': isArchived,
      'allowDownloads': allowDeviceDownload,
      'preventRecording': preventRecording,
      'restrictToSingleDevice': restrictToSingleDevice,
    };
  }

  CourseDetail toEntity({
    bool? isArchivedOverride,
    StudentIdGenerationType? idGenTypeOverride,
  }) {
    return CourseDetail(
      courseId: courseId,
      courseName: courseName,
      courseCode: courseCode,
      description: description,
      coverImageUrl: coverImageUrl,
      maxStudents: maxStudents,
      specifiedDomain: specifiedDomain,
      generatedCode: generatedCode,
      coursePolicy: coursePolicy,
      gradingPolicy: gradingPolicy,
      numberOfStudentsEnrolled: numberOfStudentsEnrolled,
      allowWaitlist: allowWaitlist,
      visibility: visibility,
      userRole: userRole,
      studentIdInCourse: studentIdInCourse,
      idGenType: idGenType ?? idGenTypeOverride,
      isArchived: isArchivedOverride ?? isArchived,
      allowDeviceDownload: allowDeviceDownload,
      preventRecording: preventRecording,
      restrictToSingleDevice: restrictToSingleDevice,
    );
  }

  CourseDetailModel copyWith({
    int? numberOfStudentsEnrolled,
    StudentIdGenerationType? idGenType,
    bool? isArchived,
    bool? allowDeviceDownload,
    bool? restrictToSingleDevice,
  }) {
    return CourseDetailModel(
      courseId: courseId,
      courseName: courseName,
      courseCode: courseCode,
      description: description,
      coverImageUrl: coverImageUrl,
      maxStudents: maxStudents,
      specifiedDomain: specifiedDomain,
      generatedCode: generatedCode,
      coursePolicy: coursePolicy,
      gradingPolicy: gradingPolicy,
      numberOfStudentsEnrolled:
          numberOfStudentsEnrolled ?? this.numberOfStudentsEnrolled,
      allowWaitlist: allowWaitlist,
      visibility: visibility,
      userRole: userRole,
      studentIdInCourse: studentIdInCourse,
      idGenType: idGenType ?? this.idGenType,
      isArchived: isArchived ?? this.isArchived,
      allowDeviceDownload: allowDeviceDownload ?? this.allowDeviceDownload,
      preventRecording: preventRecording,
      restrictToSingleDevice:
          restrictToSingleDevice ?? this.restrictToSingleDevice,
    );
  }

  static bool isArchivedStatus(dynamic raw) {
    if (raw is int) return raw == 1;
    final normalized = raw.toString().trim().toLowerCase();
    return normalized == '1' || normalized == 'archived';
  }

  static String? _nullableString(dynamic raw) {
    if (raw == null) return null;
    final trimmed = raw.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static int? _parseInt(dynamic raw) {
    if (raw == null) return null;
    return switch (raw) {
      int n => n,
      num n => n.toInt(),
      String s => int.tryParse(s.trim()),
      _ => null,
    };
  }

  static bool _parseBool(dynamic raw, {required bool fallback}) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }
}
