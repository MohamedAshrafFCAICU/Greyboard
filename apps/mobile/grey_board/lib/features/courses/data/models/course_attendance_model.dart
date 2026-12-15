import '../../domain/entities/course_attendance.dart';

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

double _parseDouble(dynamic raw, {double fallback = 0.0}) {
  if (raw == null) return fallback;
  return switch (raw) {
    double d => d,
    num n => n.toDouble(),
    String s => double.tryParse(s.trim()) ?? fallback,
    _ => fallback,
  };
}

bool _parseBool(dynamic raw, {bool fallback = false}) {
  if (raw == null) return fallback;
  return switch (raw) {
    bool b => b,
    num n => n != 0,
    String s => switch (s.trim().toLowerCase()) {
      'true' || '1' => true,
      'false' || '0' => false,
      _ => fallback,
    },
    _ => fallback,
  };
}

DateTime _parseUtcDateRequired(dynamic raw) {
  final str = raw?.toString().trim() ?? '';
  if (str.isEmpty) {
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
  final hasZone =
      str.endsWith('Z') ||
      str.endsWith('z') ||
      RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(str);
  final normalized = hasZone ? str : '${str}Z';
  return DateTime.tryParse(normalized)?.toUtc() ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

class AttendanceScanModel extends AttendanceScan {
  const AttendanceScanModel({
    required super.scanId,
    required super.studentUserId,
    super.studentIdInCourse,
    required super.studentFullName,
  });

  factory AttendanceScanModel.fromEntity(AttendanceScan entity) {
    if (entity is AttendanceScanModel) return entity;
    return AttendanceScanModel(
      scanId: entity.scanId,
      studentUserId: entity.studentUserId,
      studentIdInCourse: entity.studentIdInCourse,
      studentFullName: entity.studentFullName,
    );
  }

  factory AttendanceScanModel.fromJson(Map<String, dynamic> json) {
    return AttendanceScanModel(
      scanId: (json['scanId'] ?? json['ScanId'] ?? '').toString().trim(),
      studentUserId: (json['studentUserId'] ?? json['StudentUserId'] ?? '')
          .toString()
          .trim(),
      studentIdInCourse: _nullableString(
        json['studentIdInCourse'] ?? json['StudentIdInCourse'],
      ),
      studentFullName:
          (json['studentFullName'] ?? json['StudentFullName'] ?? '')
              .toString()
              .trim(),
    );
  }

  static AttendanceScanModel? fromLocalJson(Map<String, dynamic> json) {
    final model = AttendanceScanModel.fromJson(json);
    if (model.scanId.isEmpty && model.studentUserId.isEmpty) return null;
    return model;
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    'scanId': scanId,
    'studentUserId': studentUserId,
    'studentIdInCourse': studentIdInCourse,
    'studentFullName': studentFullName,
  };

  AttendanceScan toEntity() => AttendanceScan(
    scanId: scanId,
    studentUserId: studentUserId,
    studentIdInCourse: studentIdInCourse,
    studentFullName: studentFullName,
  );
}

class AttendanceTopicModel extends AttendanceTopic {
  const AttendanceTopicModel({
    required super.id,
    required super.topicName,
    required super.totalNumberOfAttendedStudents,
    required super.totalPoints,
    super.isPublished = false,
    super.scans = const <AttendanceScan>[],
  });

  factory AttendanceTopicModel.fromEntity(AttendanceTopic entity) {
    if (entity is AttendanceTopicModel) return entity;
    return AttendanceTopicModel(
      id: entity.id,
      topicName: entity.topicName,
      totalNumberOfAttendedStudents: entity.totalNumberOfAttendedStudents,
      totalPoints: entity.totalPoints,
      isPublished: entity.isPublished,
      scans: entity.scans
          .map(AttendanceScanModel.fromEntity)
          .toList(growable: false),
    );
  }

  factory AttendanceTopicModel.fromJson(Map<String, dynamic> json) {
    final rawScans = json['scans'] ?? json['Scans'];
    final scans = <AttendanceScanModel>[];
    if (rawScans is List) {
      for (final item in rawScans) {
        if (item is Map) {
          final parsed = AttendanceScanModel.fromLocalJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed != null) scans.add(parsed);
        }
      }
    }
    final attended = _parseInt(
      json['totalNumberOfAttendedStudents'] ??
          json['TotalNumberOfAttendedStudents'],
    );
    return AttendanceTopicModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      topicName: (json['topicName'] ?? json['TopicName'] ?? '')
          .toString()
          .trim(),
      totalNumberOfAttendedStudents: attended < 0 ? 0 : attended,
      totalPoints: _parseDouble(json['totalPoints'] ?? json['TotalPoints']),
      isPublished: _parseBool(json['isPublished'] ?? json['IsPublished']),
      scans: List<AttendanceScan>.unmodifiable(scans),
    );
  }

  static AttendanceTopicModel? fromLocalJson(Map<String, dynamic> json) {
    final model = AttendanceTopicModel.fromJson(json);
    if (model.id.isEmpty) return null;
    return model;
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    'id': id,
    'topicName': topicName,
    'totalNumberOfAttendedStudents': totalNumberOfAttendedStudents,
    'totalPoints': totalPoints,
    'isPublished': isPublished,
    'scans': scans
        .map((s) => AttendanceScanModel.fromEntity(s).toLocalJson())
        .toList(growable: false),
  };

  AttendanceTopic toEntity() => AttendanceTopic(
    id: id,
    topicName: topicName,
    totalNumberOfAttendedStudents: totalNumberOfAttendedStudents,
    totalPoints: totalPoints,
    isPublished: isPublished,
    scans: List<AttendanceScan>.unmodifiable(
      scans.map((s) => s is AttendanceScanModel ? s.toEntity() : s),
    ),
  );
}

class StudentAttendanceRecordModel extends StudentAttendanceRecord {
  const StudentAttendanceRecordModel({
    required super.attendanceId,
    required super.gradeItemId,
    required super.topicName,
    required super.totalPoints,
    super.score,
    required super.hasAttended,
  });

  factory StudentAttendanceRecordModel.fromEntity(
    StudentAttendanceRecord entity,
  ) {
    if (entity is StudentAttendanceRecordModel) return entity;
    return StudentAttendanceRecordModel(
      attendanceId: entity.attendanceId,
      gradeItemId: entity.gradeItemId,
      topicName: entity.topicName,
      totalPoints: entity.totalPoints,
      score: entity.score,
      hasAttended: entity.hasAttended,
    );
  }

  static StudentAttendanceRecordModel? fromLocalJson(
    Map<String, dynamic> json,
  ) {
    final attendanceId = (json['attendanceId'] ?? json['AttendanceId'] ?? '')
        .toString()
        .trim();
    final gradeItemId = (json['gradeItemId'] ?? json['GradeItemId'] ?? '')
        .toString()
        .trim();
    if (attendanceId.isEmpty && gradeItemId.isEmpty) return null;
    final rawScore = json['score'] ?? json['Score'];
    final double? score = rawScore == null ? null : _parseDouble(rawScore);
    return StudentAttendanceRecordModel(
      attendanceId: attendanceId,
      gradeItemId: gradeItemId,
      topicName: (json['topicName'] ?? json['TopicName'] ?? '')
          .toString()
          .trim(),
      totalPoints: _parseDouble(json['totalPoints'] ?? json['TotalPoints']),
      score: score,
      hasAttended: _parseBool(json['hasAttended'] ?? json['HasAttended']),
    );
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    'attendanceId': attendanceId,
    'gradeItemId': gradeItemId,
    'topicName': topicName,
    'totalPoints': totalPoints,
    'score': score,
    'hasAttended': hasAttended,
  };

  StudentAttendanceRecord toEntity() => StudentAttendanceRecord(
    attendanceId: attendanceId,
    gradeItemId: gradeItemId,
    topicName: topicName,
    totalPoints: totalPoints,
    score: score,
    hasAttended: hasAttended,
  );
}

class GeneratedAttendanceQrModel extends GeneratedAttendanceQr {
  const GeneratedAttendanceQrModel({
    required super.qrCodeId,
    required super.generatedCode,
    required super.expiresAtUtc,
    required super.durationInMinutes,
    required super.attendanceId,
    required super.topicName,
  });

  factory GeneratedAttendanceQrModel.fromJson(Map<String, dynamic> json) {
    return GeneratedAttendanceQrModel(
      qrCodeId: (json['qrCodeId'] ?? json['QRCodeId'] ?? '').toString().trim(),
      generatedCode: (json['generatedCode'] ?? json['GeneratedCode'] ?? '')
          .toString()
          .trim(),
      expiresAtUtc: _parseUtcDateRequired(
        json['expiresAt'] ?? json['ExpiresAt'],
      ),
      durationInMinutes: _parseInt(
        json['durationInMinutes'] ?? json['DurationInMinutes'],
      ),
      attendanceId: (json['attendanceId'] ?? json['AttendanceId'] ?? '')
          .toString()
          .trim(),
      topicName: (json['topicName'] ?? json['TopicName'] ?? '')
          .toString()
          .trim(),
    );
  }

  GeneratedAttendanceQr toEntity() => GeneratedAttendanceQr(
    qrCodeId: qrCodeId,
    generatedCode: generatedCode,
    expiresAtUtc: expiresAtUtc,
    durationInMinutes: durationInMinutes,
    attendanceId: attendanceId,
    topicName: topicName,
  );
}

class CourseAttendanceBundleModel {
  static const int currentSchemaVersion = 1;

  final String courseId;
  final bool isStudentView;
  final List<AttendanceTopicModel> topics;
  final List<StudentAttendanceRecordModel> studentRecords;

  const CourseAttendanceBundleModel({
    required this.courseId,
    required this.isStudentView,
    this.topics = const <AttendanceTopicModel>[],
    this.studentRecords = const <StudentAttendanceRecordModel>[],
  });

  factory CourseAttendanceBundleModel.fromEntity(
    CourseAttendanceSnapshot snapshot,
  ) {
    return CourseAttendanceBundleModel(
      courseId: snapshot.courseId,
      isStudentView: snapshot.isStudentView,
      topics: snapshot.topics
          .map(AttendanceTopicModel.fromEntity)
          .toList(growable: false),
      studentRecords: snapshot.studentRecords
          .map(StudentAttendanceRecordModel.fromEntity)
          .toList(growable: false),
    );
  }

  static CourseAttendanceBundleModel? fromLocalJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
  }) {
    final version = _parseInt(json['_schemaVersion'], fallback: 1);
    if (version > currentSchemaVersion) return null;

    final rawCourseId = (json['courseId'] ?? fallbackCourseId)
        .toString()
        .trim();
    final isStudentView = _parseBool(json['isStudentView']);

    final rawTopics = json['topics'];
    final topics = <AttendanceTopicModel>[];
    if (rawTopics is List) {
      for (final item in rawTopics) {
        if (item is Map) {
          final parsed = AttendanceTopicModel.fromLocalJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed != null) topics.add(parsed);
        }
      }
    }

    final rawStudentRecords = json['studentRecords'];
    final studentRecords = <StudentAttendanceRecordModel>[];
    if (rawStudentRecords is List) {
      for (final item in rawStudentRecords) {
        if (item is Map) {
          final parsed = StudentAttendanceRecordModel.fromLocalJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed != null) studentRecords.add(parsed);
        }
      }
    }

    return CourseAttendanceBundleModel(
      courseId: rawCourseId.isEmpty ? fallbackCourseId : rawCourseId,
      isStudentView: isStudentView,
      topics: List<AttendanceTopicModel>.unmodifiable(topics),
      studentRecords: List<StudentAttendanceRecordModel>.unmodifiable(
        studentRecords,
      ),
    );
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'courseId': courseId,
    'isStudentView': isStudentView,
    'topics': topics.map((t) => t.toLocalJson()).toList(growable: false),
    'studentRecords': studentRecords
        .map((r) => r.toLocalJson())
        .toList(growable: false),
  };

  CourseAttendanceSnapshot toEntity() => CourseAttendanceSnapshot(
    courseId: courseId,
    isStudentView: isStudentView,
    topics: List<AttendanceTopic>.unmodifiable(topics.map((t) => t.toEntity())),
    studentRecords: List<StudentAttendanceRecord>.unmodifiable(
      studentRecords.map((r) => r.toEntity()),
    ),
  );
}
