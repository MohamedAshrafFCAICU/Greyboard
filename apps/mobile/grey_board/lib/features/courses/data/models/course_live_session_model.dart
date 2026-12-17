import '../../domain/entities/course_live_session.dart';

bool _parseDefBool(Object? raw, {bool fallback = false}) {
  if (raw is bool) return raw;
  if (raw is num) return raw != 0;
  if (raw is String) {
    final norm = raw.trim().toLowerCase();
    if (norm == 'true' || norm == '1') return true;
    if (norm == 'false' || norm == '0') return false;
  }
  return fallback;
}

int _parseDefInt(Object? raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

DateTime? _parseUtcNullable(Object? raw) {
  final text = raw?.toString().trim() ?? '';
  if (text.isEmpty) return null;
  final hasZone =
      text.endsWith('Z') ||
      text.endsWith('z') ||
      RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(text);
  final normalized = hasZone ? text : '${text}Z';
  return DateTime.tryParse(normalized)?.toUtc();
}

String? _trimNullable(Object? raw) {
  final s = raw?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

/// DTO + encrypted Hive model for [CourseLiveSession] (safe metadata only).
class CourseLiveSessionModel extends CourseLiveSession {
  static const int currentSchemaVersion = 1;

  const CourseLiveSessionModel({
    required super.id,
    required super.courseId,
    required super.title,
    super.description,
    required super.roomName,
    required super.status,
    super.scheduledAtUtc,
    super.startedAtUtc,
    super.endedAtUtc,
    required super.isStrictProtected,
    required super.enableWatermark,
    required super.allowStudentRecording,
    super.violationCount,
    required super.createdOnUtc,
  });

  factory CourseLiveSessionModel.fromJson(
    Map<String, dynamic> json, {
    String? fallbackCourseId,
  }) {
    final id = (json['id'] ?? json['Id'] ?? '').toString().trim();
    final courseId =
        (json['courseId'] ?? json['CourseId'] ?? fallbackCourseId ?? '')
            .toString()
            .trim();
    final title = (json['title'] ?? json['Title'] ?? '').toString().trim();
    final roomName = (json['roomName'] ?? json['RoomName'] ?? '')
        .toString()
        .trim();
    final createdOn =
        _parseUtcNullable(json['createdOn'] ?? json['CreatedOn']) ??
        DateTime.now().toUtc();

    return CourseLiveSessionModel(
      id: id,
      courseId: courseId,
      title: title,
      description: _trimNullable(json['description'] ?? json['Description']),
      roomName: roomName,
      status: LiveSessionStatus.fromWire(json['status'] ?? json['Status']),
      scheduledAtUtc: _parseUtcNullable(
        json['scheduledAt'] ?? json['ScheduledAt'],
      ),
      startedAtUtc: _parseUtcNullable(json['startedAt'] ?? json['StartedAt']),
      endedAtUtc: _parseUtcNullable(json['endedAt'] ?? json['EndedAt']),
      isStrictProtected: _parseDefBool(
        json['isStrictProtected'] ?? json['IsStrictProtected'],
      ),
      enableWatermark: _parseDefBool(
        json['enableWatermark'] ?? json['EnableWatermark'],
        fallback: true,
      ),
      allowStudentRecording: _parseDefBool(
        json['allowStudentRecording'] ?? json['AllowStudentRecording'],
      ),
      violationCount: _parseDefInt(
        json['violationCount'] ?? json['ViolationCount'],
      ),
      createdOnUtc: createdOn,
    );
  }

  static CourseLiveSessionModel? fromLocalJson(Map<String, dynamic> json) {
    final schemaVersion = _parseDefInt(json['_schemaVersion']);
    if (schemaVersion != currentSchemaVersion) return null;
    final model = CourseLiveSessionModel.fromJson(json);
    if (model.id.isEmpty || model.courseId.isEmpty) return null;
    return model;
  }

  factory CourseLiveSessionModel.fromEntity(CourseLiveSession entity) {
    return CourseLiveSessionModel(
      id: entity.id,
      courseId: entity.courseId,
      title: entity.title,
      description: entity.description,
      roomName: entity.roomName,
      status: entity.status,
      scheduledAtUtc: entity.scheduledAtUtc,
      startedAtUtc: entity.startedAtUtc,
      endedAtUtc: entity.endedAtUtc,
      isStrictProtected: entity.isStrictProtected,
      enableWatermark: entity.enableWatermark,
      allowStudentRecording: entity.allowStudentRecording,
      violationCount: entity.violationCount,
      createdOnUtc: entity.createdOnUtc,
    );
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'courseId': courseId,
    'title': title,
    if (description != null) 'description': description,
    'roomName': roomName,
    'status': status.wireValue,
    if (scheduledAtUtc != null)
      'scheduledAt': scheduledAtUtc!.toUtc().toIso8601String(),
    if (startedAtUtc != null)
      'startedAt': startedAtUtc!.toUtc().toIso8601String(),
    if (endedAtUtc != null) 'endedAt': endedAtUtc!.toUtc().toIso8601String(),
    'isStrictProtected': isStrictProtected,
    'enableWatermark': enableWatermark,
    'allowStudentRecording': allowStudentRecording,
    'violationCount': violationCount,
    'createdOn': createdOnUtc.toUtc().toIso8601String(),
  };

  CourseLiveSession toEntity() => CourseLiveSession(
    id: id,
    courseId: courseId,
    title: title,
    description: description,
    roomName: roomName,
    status: status,
    scheduledAtUtc: scheduledAtUtc,
    startedAtUtc: startedAtUtc,
    endedAtUtc: endedAtUtc,
    isStrictProtected: isStrictProtected,
    enableWatermark: enableWatermark,
    allowStudentRecording: allowStudentRecording,
    violationCount: violationCount,
    createdOnUtc: createdOnUtc,
  );
}

/// Strictly Tier-1 RAM-only DTO for `POST .../join` (never persisted to Hive).
class JoinLiveSessionInfoModel extends JoinLiveSessionInfo {
  const JoinLiveSessionInfoModel({
    required super.sessionId,
    required super.title,
    required super.jitsiDomain,
    required super.roomName,
    super.jwt,
    required super.isModerator,
    required super.displayName,
    required super.email,
    super.studentIdInCourse,
    required super.isStrictProtected,
    required super.enableWatermark,
    required super.allowStudentRecording,
    required super.watermarkText,
  });

  factory JoinLiveSessionInfoModel.fromJson(Map<String, dynamic> json) {
    final domain =
        _trimNullable(json['jitsiDomain'] ?? json['JitsiDomain']) ??
        'meet.jit.si';
    return JoinLiveSessionInfoModel(
      sessionId: (json['sessionId'] ?? json['SessionId'] ?? '')
          .toString()
          .trim(),
      title: (json['title'] ?? json['Title'] ?? '').toString().trim(),
      jitsiDomain: domain,
      roomName: (json['roomName'] ?? json['RoomName'] ?? '').toString().trim(),
      jwt: _trimNullable(json['jwt'] ?? json['Jwt']),
      isModerator: _parseDefBool(json['isModerator'] ?? json['IsModerator']),
      displayName: (json['displayName'] ?? json['DisplayName'] ?? '')
          .toString()
          .trim(),
      email: (json['email'] ?? json['Email'] ?? '').toString().trim(),
      studentIdInCourse: _trimNullable(
        json['studentIdInCourse'] ?? json['StudentIdInCourse'],
      ),
      isStrictProtected: _parseDefBool(
        json['isStrictProtected'] ?? json['IsStrictProtected'],
      ),
      enableWatermark: _parseDefBool(
        json['enableWatermark'] ?? json['EnableWatermark'],
      ),
      allowStudentRecording: _parseDefBool(
        json['allowStudentRecording'] ?? json['AllowStudentRecording'],
      ),
      watermarkText: (json['watermarkText'] ?? json['WatermarkText'] ?? '')
          .toString()
          .trim(),
    );
  }
}

/// Strictly Tier-1 RAM-only DTO for `GET .../violations` (never persisted to Hive).
class LiveSessionViolationModel extends LiveSessionViolation {
  const LiveSessionViolationModel({
    required super.id,
    required super.liveSessionId,
    required super.userId,
    required super.userFullName,
    super.studentIdInCourse,
    required super.violationType,
    required super.details,
    required super.clientPlatform,
    required super.occurredAtUtc,
  });

  factory LiveSessionViolationModel.fromJson(Map<String, dynamic> json) {
    return LiveSessionViolationModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      liveSessionId: (json['liveSessionId'] ?? json['LiveSessionId'] ?? '')
          .toString()
          .trim(),
      userId: (json['userId'] ?? json['UserId'] ?? '').toString().trim(),
      userFullName: (json['userFullName'] ?? json['UserFullName'] ?? '')
          .toString()
          .trim(),
      studentIdInCourse: _trimNullable(
        json['studentIdInCourse'] ?? json['StudentIdInCourse'],
      ),
      violationType: LiveSessionViolationType.fromWire(
        json['violationType'] ?? json['ViolationType'],
      ),
      details: (json['details'] ?? json['Details'] ?? '').toString().trim(),
      clientPlatform:
          _trimNullable(json['clientPlatform'] ?? json['ClientPlatform']) ??
          'Web',
      occurredAtUtc:
          _parseUtcNullable(json['occurredAt'] ?? json['OccurredAt']) ??
          DateTime.now().toUtc(),
    );
  }
}
