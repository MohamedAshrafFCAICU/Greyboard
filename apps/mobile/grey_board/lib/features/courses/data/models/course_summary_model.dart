import '../../../../core/utils/localized_field_resolver.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/course_summary.dart';
import 'course_detail_model.dart';

/// Wire DTO and local Hive JSON serializer for [CourseSummary].
class CourseSummaryModel {
  static const int schemaVersion = 1;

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

  const CourseSummaryModel({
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

  factory CourseSummaryModel.fromJson(
    Map<String, dynamic> json, {
    bool isArabic = false,
    bool? isArchivedOverride,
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
    final resolvedCreator = LocalizedFieldResolver.resolve(
      json,
      'creatorName',
      isArabic: isArabic,
    );

    final rawCount =
        json['numberOfStudentsEnrolled'] ?? json['NumberOfStudentsEnrolled'];
    final count = switch (rawCount) {
      int n => n,
      num n => n.toInt(),
      String s => int.tryParse(s.trim()) ?? 0,
      _ => 0,
    };

    final rawArchived = json['isArchived'] ?? json['IsArchived'];
    final rawStatus = json['status'] ?? json['Status'];
    final parsedArchived =
        isArchivedOverride ??
        (rawArchived != null
            ? _parseBool(rawArchived, fallback: false)
            : (rawStatus != null &&
                  CourseDetailModel.isArchivedStatus(rawStatus)));
    final rawAllowDownloads =
        json['allowDownloads'] ??
        json['AllowDownloads'] ??
        json['allowDeviceDownload'];
    final parsedAllowDownloads = _parseBool(rawAllowDownloads, fallback: false);

    return CourseSummaryModel(
      courseId: (json['courseId'] ?? json['CourseId'] ?? '').toString().trim(),
      courseName: resolvedName,
      courseCode: _nullableString(json['courseCode'] ?? json['CourseCode']),
      description: resolvedDescription.isEmpty ? null : resolvedDescription,
      coverImageUrl: _nullableString(
        json['coverImageUrl'] ?? json['CoverImageUrl'],
      ),
      numberOfStudentsEnrolled: count < 0 ? 0 : count,
      creatorName: resolvedCreator,
      userRole: CourseUserRole.fromWire(
        (json['userRole'] ?? json['UserRole'])?.toString(),
      ),
      enrollmentDate: _parseUtcDateTime(
        json['enrollmentDate'] ?? json['EnrollmentDate'],
      ),
      idGenType: StudentIdGenerationType.fromWire(
        json['idGenType'] ?? json['IdGenType'],
      ),
      isArchived: parsedArchived,
      allowDeviceDownload: parsedAllowDownloads,
      restrictToSingleDevice: _parseBool(
        json['restrictToSingleDevice'] ?? json['RestrictToSingleDevice'],
        fallback: false,
      ),
    );
  }

  static CourseSummaryModel? fromLocalJson(
    Map<String, dynamic> json, {
    bool isArchivedFallback = false,
  }) {
    final version = json['_schemaVersion'];
    if (version != schemaVersion) return null;
    final model = CourseSummaryModel.fromJson(
      json,
      isArchivedOverride: json.containsKey('isArchived')
          ? _parseBool(json['isArchived'], fallback: isArchivedFallback)
          : isArchivedFallback,
    );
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
      'numberOfStudentsEnrolled': numberOfStudentsEnrolled,
      'creatorName': creatorName,
      'userRole': userRole?.name,
      'enrollmentDate': enrollmentDate?.toUtc().toIso8601String(),
      'idGenType': idGenType?.wireValue,
      'isArchived': isArchived,
      'allowDownloads': allowDeviceDownload,
      'restrictToSingleDevice': restrictToSingleDevice,
    };
  }

  CourseSummary toEntity() {
    return CourseSummary(
      courseId: courseId,
      courseName: courseName,
      courseCode: courseCode,
      description: description,
      coverImageUrl: coverImageUrl,
      numberOfStudentsEnrolled: numberOfStudentsEnrolled,
      creatorName: creatorName,
      userRole: userRole,
      enrollmentDate: enrollmentDate,
      idGenType: idGenType,
      isArchived: isArchived,
      allowDeviceDownload: allowDeviceDownload,
      restrictToSingleDevice: restrictToSingleDevice,
    );
  }

  static String? _nullableString(dynamic raw) {
    if (raw == null) return null;
    final trimmed = raw.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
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

  /// Parses UTC timestamps defensively, appending `'Z'` when the backend omits
  /// an explicit offset.
  static DateTime? _parseUtcDateTime(dynamic raw) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    if (text.isEmpty) return null;

    final hasOffset =
        text.endsWith('Z') ||
        text.endsWith('z') ||
        RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(text);
    final normalized = (text.contains('T') && !hasOffset) ? '${text}Z' : text;
    final parsed = DateTime.tryParse(normalized);
    return parsed?.toUtc();
  }
}
