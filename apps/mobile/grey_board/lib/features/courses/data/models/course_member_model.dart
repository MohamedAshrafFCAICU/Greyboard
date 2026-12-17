import '../../domain/entities/course_member.dart';

String? _nullableString(dynamic raw) {
  if (raw == null) return null;
  final trimmed = raw.toString().trim();
  return trimmed.isEmpty ? null : trimmed;
}

int _parseInt(dynamic raw, {int fallback = 0}) {
  if (raw == null) return fallback;
  return switch (raw) {
    int n => n,
    num n => n.toInt(),
    String s => int.tryParse(s.trim()) ?? fallback,
    _ => fallback,
  };
}

DateTime? _parseUtcDate(dynamic raw) {
  if (raw == null) return null;
  final str = raw.toString().trim();
  if (str.isEmpty) return null;
  final hasZone =
      str.endsWith('Z') ||
      str.endsWith('z') ||
      RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(str);
  final normalized = hasZone ? str : '${str}Z';
  return DateTime.tryParse(normalized)?.toUtc();
}

/// Wire DTO and local Hive JSON serializer for [CourseMember].
class CourseMemberModel extends CourseMember {
  const CourseMemberModel({
    required super.userId,
    required super.firstName,
    required super.lastName,
    required super.email,
    super.profilePicUrl,
    super.studentIdInCourse,
    required super.role,
    super.enrollmentRequestedAt,
    super.boundDeviceName,
    super.boundDevicePlatform,
    super.deviceBoundAt,
    super.hasBoundDevice = false,
  });

  factory CourseMemberModel.fromEntity(CourseMember entity) {
    if (entity is CourseMemberModel) return entity;
    return CourseMemberModel(
      userId: entity.userId,
      firstName: entity.firstName,
      lastName: entity.lastName,
      email: entity.email,
      profilePicUrl: entity.profilePicUrl,
      studentIdInCourse: entity.studentIdInCourse,
      role: entity.role,
      enrollmentRequestedAt: entity.enrollmentRequestedAt,
      boundDeviceName: entity.boundDeviceName,
      boundDevicePlatform: entity.boundDevicePlatform,
      deviceBoundAt: entity.deviceBoundAt,
      hasBoundDevice: entity.hasBoundDevice,
    );
  }

  factory CourseMemberModel.fromJson(Map<String, dynamic> json) {
    final boundName = _nullableString(
      json['boundDeviceName'] ?? json['BoundDeviceName'],
    );
    final boundPlatform = _nullableString(
      json['boundDevicePlatform'] ?? json['BoundDevicePlatform'],
    );
    final boundAt = _parseUtcDate(
      json['deviceBoundAt'] ?? json['DeviceBoundAt'],
    );
    final rawHasBound = json['hasBoundDevice'] ?? json['HasBoundDevice'];
    final hasBound = rawHasBound is bool
        ? rawHasBound
        : (boundAt != null || boundName != null);

    return CourseMemberModel(
      userId: (json['userId'] ?? json['UserId'] ?? '').toString().trim(),
      firstName: (json['firstName'] ?? json['FirstName'] ?? '')
          .toString()
          .trim(),
      lastName: (json['lastName'] ?? json['LastName'] ?? '').toString().trim(),
      email: (json['email'] ?? json['Email'] ?? '').toString().trim(),
      profilePicUrl: _nullableString(
        json['profilePicUrl'] ??
            json['ProfilePicUrl'] ??
            json['profilePictureUrl'] ??
            json['ProfilePictureUrl'],
      ),
      studentIdInCourse: _nullableString(
        json['studentIdInCourse'] ?? json['StudentIdInCourse'],
      ),
      role: CourseMemberRole.fromWire(
        (json['role'] ?? json['Role'])?.toString(),
      ),
      enrollmentRequestedAt: _parseUtcDate(
        json['enrollmentRequestedAt'] ?? json['EnrollmentRequestedAt'],
      ),
      boundDeviceName: boundName,
      boundDevicePlatform: boundPlatform,
      deviceBoundAt: boundAt,
      hasBoundDevice: hasBound,
    );
  }

  static CourseMemberModel? fromLocalJson(Map<String, dynamic> json) {
    final model = CourseMemberModel.fromJson(json);
    if (model.userId.isEmpty) return null;
    return model;
  }

  Map<String, dynamic> toLocalJson() {
    return <String, dynamic>{
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'profilePicUrl': profilePicUrl,
      'studentIdInCourse': studentIdInCourse,
      'role': role.name,
      'enrollmentRequestedAt': enrollmentRequestedAt?.toIso8601String(),
      'boundDeviceName': boundDeviceName,
      'boundDevicePlatform': boundDevicePlatform,
      'deviceBoundAt': deviceBoundAt?.toIso8601String(),
      'hasBoundDevice': hasBoundDevice,
    };
  }

  CourseMember toEntity() => CourseMember(
    userId: userId,
    firstName: firstName,
    lastName: lastName,
    email: email,
    profilePicUrl: profilePicUrl,
    studentIdInCourse: studentIdInCourse,
    role: role,
    enrollmentRequestedAt: enrollmentRequestedAt,
    boundDeviceName: boundDeviceName,
    boundDevicePlatform: boundDevicePlatform,
    deviceBoundAt: deviceBoundAt,
    hasBoundDevice: hasBoundDevice,
  );
}

/// Wire DTO and local Hive JSON serializer for [WaitingListRequest].
class WaitingListRequestModel extends WaitingListRequest {
  const WaitingListRequestModel({
    required super.userId,
    required super.firstName,
    required super.lastName,
    required super.email,
    super.profilePicUrl,
    super.studentIdInCourse,
    required super.requestedAt,
  });

  factory WaitingListRequestModel.fromEntity(WaitingListRequest entity) {
    if (entity is WaitingListRequestModel) return entity;
    return WaitingListRequestModel(
      userId: entity.userId,
      firstName: entity.firstName,
      lastName: entity.lastName,
      email: entity.email,
      profilePicUrl: entity.profilePicUrl,
      studentIdInCourse: entity.studentIdInCourse,
      requestedAt: entity.requestedAt,
    );
  }

  factory WaitingListRequestModel.fromJson(Map<String, dynamic> json) {
    return WaitingListRequestModel(
      userId: (json['userId'] ?? json['UserId'] ?? '').toString().trim(),
      firstName: (json['firstName'] ?? json['FirstName'] ?? '')
          .toString()
          .trim(),
      lastName: (json['lastName'] ?? json['LastName'] ?? '').toString().trim(),
      email: (json['email'] ?? json['Email'] ?? '').toString().trim(),
      profilePicUrl: _nullableString(
        json['profilePicUrl'] ??
            json['ProfilePicUrl'] ??
            json['profilePictureUrl'] ??
            json['ProfilePictureUrl'],
      ),
      studentIdInCourse: _nullableString(
        json['studentIdInCourse'] ?? json['StudentIdInCourse'],
      ),
      requestedAt:
          _parseUtcDate(json['requestedAt'] ?? json['RequestedAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  static WaitingListRequestModel? fromLocalJson(Map<String, dynamic> json) {
    final model = WaitingListRequestModel.fromJson(json);
    if (model.userId.isEmpty) return null;
    return model;
  }

  Map<String, dynamic> toLocalJson() {
    return <String, dynamic>{
      'userId': userId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'profilePicUrl': profilePicUrl,
      'studentIdInCourse': studentIdInCourse,
      'requestedAt': requestedAt.toIso8601String(),
    };
  }

  WaitingListRequest toEntity() => WaitingListRequest(
    userId: userId,
    firstName: firstName,
    lastName: lastName,
    email: email,
    profilePicUrl: profilePicUrl,
    studentIdInCourse: studentIdInCourse,
    requestedAt: requestedAt,
  );
}

/// Parsed response for `GET /api/course/{id}/enrollments`.
class CourseEnrollmentsPayloadModel {
  final int numberOfStudents;
  final List<CourseMemberModel> enrollments;

  const CourseEnrollmentsPayloadModel({
    required this.numberOfStudents,
    required this.enrollments,
  });

  factory CourseEnrollmentsPayloadModel.fromJson(Map<String, dynamic> json) {
    final rawCount = json['numberOfStudents'] ?? json['NumberOfStudents'];
    final parsedCount = _parseInt(rawCount);
    final rawList = json['enrollments'] ?? json['Enrollments'];
    final items = rawList is List
        ? rawList
              .whereType<Map>()
              .map(
                (item) =>
                    CourseMemberModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .where((m) => m.userId.isNotEmpty)
              .toList(growable: false)
        : const <CourseMemberModel>[];
    return CourseEnrollmentsPayloadModel(
      numberOfStudents: parsedCount < 0 ? 0 : parsedCount,
      enrollments: items,
    );
  }
}

/// Parsed response for `POST /api/course/{id}/enrollments/respond-bulk`.
class BulkEnrollmentRespondResultModel extends BulkEnrollmentRespondResult {
  const BulkEnrollmentRespondResultModel({
    required super.totalProcessed,
    required super.acceptedCount,
    required super.rejectedCount,
    required super.rejectedDueToCapacityCount,
  });

  factory BulkEnrollmentRespondResultModel.fromJson(Map<String, dynamic> json) {
    return BulkEnrollmentRespondResultModel(
      totalProcessed: _parseInt(
        json['totalProcessed'] ?? json['TotalProcessed'],
      ),
      acceptedCount: _parseInt(json['acceptedCount'] ?? json['AcceptedCount']),
      rejectedCount: _parseInt(json['rejectedCount'] ?? json['RejectedCount']),
      rejectedDueToCapacityCount: _parseInt(
        json['rejectedDueToCapacityCount'] ??
            json['RejectedDueToCapacityCount'],
      ),
    );
  }
}

/// Hive envelope stored per `courseId` in `StorageKeys.coursePeopleBox`.
class CoursePeopleBundleModel {
  static const int schemaVersion = 1;

  final String courseId;
  final int numberOfStudents;
  final List<CourseMemberModel> instructors;
  final List<CourseMemberModel> students;
  final List<WaitingListRequestModel> pendingRequests;

  const CoursePeopleBundleModel({
    required this.courseId,
    required this.numberOfStudents,
    required this.instructors,
    required this.students,
    required this.pendingRequests,
  });

  factory CoursePeopleBundleModel.fromEntity(CoursePeopleSnapshot snapshot) {
    return CoursePeopleBundleModel(
      courseId: snapshot.courseId.trim(),
      numberOfStudents: snapshot.numberOfStudents < 0
          ? 0
          : snapshot.numberOfStudents,
      instructors: snapshot.instructors
          .map(CourseMemberModel.fromEntity)
          .toList(growable: false),
      students: snapshot.students
          .map(CourseMemberModel.fromEntity)
          .toList(growable: false),
      pendingRequests: snapshot.pendingRequests
          .map(WaitingListRequestModel.fromEntity)
          .toList(growable: false),
    );
  }

  static CoursePeopleBundleModel? fromLocalJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
  }) {
    if (json['_schemaVersion'] != schemaVersion) return null;
    final courseId = (json['courseId'] ?? fallbackCourseId).toString().trim();
    if (courseId.isEmpty) return null;

    final numberOfStudents = _parseInt(json['numberOfStudents']);

    List<CourseMemberModel> parseMembers(dynamic raw) {
      if (raw is! List) return const <CourseMemberModel>[];
      return raw
          .whereType<Map>()
          .map(
            (e) =>
                CourseMemberModel.fromLocalJson(Map<String, dynamic>.from(e)),
          )
          .whereType<CourseMemberModel>()
          .toList(growable: false);
    }

    final rawPending = json['pendingRequests'];
    final pending = rawPending is List
        ? rawPending
              .whereType<Map>()
              .map(
                (e) => WaitingListRequestModel.fromLocalJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .whereType<WaitingListRequestModel>()
              .toList(growable: false)
        : const <WaitingListRequestModel>[];

    return CoursePeopleBundleModel(
      courseId: courseId,
      numberOfStudents: numberOfStudents < 0 ? 0 : numberOfStudents,
      instructors: parseMembers(json['instructors']),
      students: parseMembers(json['students']),
      pendingRequests: pending,
    );
  }

  Map<String, dynamic> toLocalJson() {
    return <String, dynamic>{
      '_schemaVersion': schemaVersion,
      'courseId': courseId,
      'numberOfStudents': numberOfStudents,
      'instructors': instructors
          .map((m) => m.toLocalJson())
          .toList(growable: false),
      'students': students.map((m) => m.toLocalJson()).toList(growable: false),
      'pendingRequests': pendingRequests
          .map((r) => r.toLocalJson())
          .toList(growable: false),
    };
  }

  CoursePeopleSnapshot toEntity() {
    return CoursePeopleSnapshot(
      courseId: courseId,
      numberOfStudents: numberOfStudents,
      instructors: List<CourseMember>.unmodifiable(
        instructors.map((m) => m.toEntity()),
      ),
      students: List<CourseMember>.unmodifiable(
        students.map((m) => m.toEntity()),
      ),
      pendingRequests: List<WaitingListRequest>.unmodifiable(
        pendingRequests.map((r) => r.toEntity()),
      ),
    );
  }
}
