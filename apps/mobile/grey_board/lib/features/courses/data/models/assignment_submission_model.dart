import '../../../../core/utils/calendar_grid_helper.dart';
import '../../domain/entities/assignment_submission.dart';

class SubmissionAttachmentModel extends SubmissionAttachment {
  static const int currentSchemaVersion = 1;

  const SubmissionAttachmentModel({
    required super.id,
    required super.fileName,
    required super.fileExtension,
    required super.fileSize,
    required super.createdOn,
  });

  factory SubmissionAttachmentModel.fromJson(Map<String, dynamic> json) {
    final fileName = (json['fileName'] ?? json['FileName'] ?? '').toString();
    final rawExt = (json['fileExtension'] ?? json['FileExtension'] ?? '')
        .toString()
        .trim();
    return SubmissionAttachmentModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      fileName: fileName,
      fileExtension: rawExt.isNotEmpty
          ? rawExt
          : _inferExtensionFromName(fileName),
      fileSize: _parseInt(json['fileSize'] ?? json['FileSize']),
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(
            json['createdOn'] ?? json['CreatedOn'],
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  static SubmissionAttachmentModel? fromLocalJson(Map<String, dynamic> json) {
    if (json['_schemaVersion'] != currentSchemaVersion) return null;
    final id = (json['id'] ?? '').toString().trim();
    if (id.isEmpty) return null;
    return SubmissionAttachmentModel(
      id: id,
      fileName: (json['fileName'] ?? '').toString(),
      fileExtension: (json['fileExtension'] ?? '').toString(),
      fileSize: _parseInt(json['fileSize']),
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(json['createdOn']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  factory SubmissionAttachmentModel.fromEntity(SubmissionAttachment entity) =>
      SubmissionAttachmentModel(
        id: entity.id,
        fileName: entity.fileName,
        fileExtension: entity.fileExtension,
        fileSize: entity.fileSize,
        createdOn: entity.createdOn,
      );

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'fileName': fileName,
    'fileExtension': fileExtension,
    'fileSize': fileSize,
    'createdOn': createdOn.toUtc().toIso8601String(),
  };

  static String _inferExtensionFromName(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot >= name.length - 1) return '';
    return name.substring(dot + 1).trim().toLowerCase();
  }
}

class StudentAssignmentSubmissionModel extends StudentAssignmentSubmission {
  static const int currentSchemaVersion = 1;

  const StudentAssignmentSubmissionModel({
    required super.id,
    required super.assignmentId,
    required super.studentUserId,
    required super.status,
    required super.isLate,
    super.lateDurationMinutes,
    super.grade,
    super.gradingStatus,
    super.gradedAt,
    required super.attachments,
    required super.createdOn,
  });

  factory StudentAssignmentSubmissionModel.fromJson(Map<String, dynamic> json) {
    final rawAttachments = json['attachments'] ?? json['Attachments'];
    final parsedAttachments = rawAttachments is List
        ? rawAttachments
              .whereType<Map>()
              .map(
                (e) => SubmissionAttachmentModel.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .where((a) => a.id.isNotEmpty)
              .toList(growable: false)
        : const <SubmissionAttachmentModel>[];

    return StudentAssignmentSubmissionModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      assignmentId: (json['assignmentId'] ?? json['AssignmentId'] ?? '')
          .toString()
          .trim(),
      studentUserId: (json['studentUserId'] ?? json['StudentUserId'] ?? '')
          .toString()
          .trim(),
      status: AssignmentSubmissionStatus.fromString(
        (json['status'] ?? json['Status'])?.toString(),
      ),
      isLate: _parseBool(json['isLate'] ?? json['IsLate']),
      lateDurationMinutes: _parseNullableInt(
        json['lateDurationMinutes'] ?? json['LateDurationMinutes'],
      ),
      grade: _parseNullableDouble(json['grade'] ?? json['Grade']),
      gradingStatus: GradingStatus.fromNullableString(
        (json['gradingStatus'] ?? json['GradingStatus'])?.toString(),
      ),
      gradedAt: CalendarGridHelper.parseUtcTimestamp(
        json['gradedAt'] ?? json['GradedAt'],
      ),
      attachments: parsedAttachments,
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(
            json['createdOn'] ?? json['CreatedOn'],
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  static StudentAssignmentSubmissionModel? fromLocalJson(
    Map<String, dynamic> json,
  ) {
    if (json['_schemaVersion'] != currentSchemaVersion) return null;
    final id = (json['id'] ?? '').toString().trim();
    final assignmentId = (json['assignmentId'] ?? '').toString().trim();
    if (id.isEmpty || assignmentId.isEmpty) return null;

    final rawAttachments = json['attachments'];
    final parsedAttachments = rawAttachments is List
        ? rawAttachments
              .whereType<Map>()
              .map(
                (e) => SubmissionAttachmentModel.fromLocalJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .whereType<SubmissionAttachmentModel>()
              .toList(growable: false)
        : const <SubmissionAttachmentModel>[];

    return StudentAssignmentSubmissionModel(
      id: id,
      assignmentId: assignmentId,
      studentUserId: (json['studentUserId'] ?? '').toString().trim(),
      status: AssignmentSubmissionStatus.fromString(json['status']?.toString()),
      isLate: _parseBool(json['isLate']),
      lateDurationMinutes: _parseNullableInt(json['lateDurationMinutes']),
      grade: _parseNullableDouble(json['grade']),
      gradingStatus: GradingStatus.fromNullableString(
        json['gradingStatus']?.toString(),
      ),
      gradedAt: CalendarGridHelper.parseUtcTimestamp(json['gradedAt']),
      attachments: parsedAttachments,
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(json['createdOn']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  factory StudentAssignmentSubmissionModel.fromEntity(
    StudentAssignmentSubmission entity,
  ) {
    return StudentAssignmentSubmissionModel(
      id: entity.id,
      assignmentId: entity.assignmentId,
      studentUserId: entity.studentUserId,
      status: entity.status,
      isLate: entity.isLate,
      lateDurationMinutes: entity.lateDurationMinutes,
      grade: entity.grade,
      gradingStatus: entity.gradingStatus,
      gradedAt: entity.gradedAt,
      attachments: entity.attachments
          .map(SubmissionAttachmentModel.fromEntity)
          .toList(growable: false),
      createdOn: entity.createdOn,
    );
  }

  StudentAssignmentSubmission toEntity() => StudentAssignmentSubmission(
    id: id,
    assignmentId: assignmentId,
    studentUserId: studentUserId,
    status: status,
    isLate: isLate,
    lateDurationMinutes: lateDurationMinutes,
    grade: grade,
    gradingStatus: gradingStatus,
    gradedAt: gradedAt,
    attachments: attachments
        .map(
          (a) => SubmissionAttachment(
            id: a.id,
            fileName: a.fileName,
            fileExtension: a.fileExtension,
            fileSize: a.fileSize,
            createdOn: a.createdOn,
          ),
        )
        .toList(growable: false),
    createdOn: createdOn,
  );

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'assignmentId': assignmentId,
    'studentUserId': studentUserId,
    'status': status.toWireString(),
    'isLate': isLate,
    if (lateDurationMinutes != null) 'lateDurationMinutes': lateDurationMinutes,
    if (grade != null) 'grade': grade,
    if (gradingStatus != null) 'gradingStatus': gradingStatus!.toWireString(),
    if (gradedAt != null) 'gradedAt': gradedAt!.toUtc().toIso8601String(),
    'attachments': attachments
        .map((a) => SubmissionAttachmentModel.fromEntity(a).toLocalJson())
        .toList(growable: false),
    'createdOn': createdOn.toUtc().toIso8601String(),
  };
}

bool _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    return lower == 'true' || lower == '1';
  }
  return false;
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? 0;
  return 0;
}

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? _parseNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}
