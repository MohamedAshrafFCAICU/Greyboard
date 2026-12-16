import '../../../../core/utils/calendar_grid_helper.dart';
import '../../domain/entities/assignment_submission.dart';
import 'assignment_submission_model.dart';

/// Wire parser for [AssignmentSubmissionListItem] (Tier-1 RAM list item).
class AssignmentSubmissionListItemModel extends AssignmentSubmissionListItem {
  const AssignmentSubmissionListItemModel({
    required super.submissionId,
    required super.studentUserId,
    required super.studentName,
    super.studentIdInCourse,
    required super.submissionDate,
    required super.isCheated,
    super.grade,
    super.gradingStatus,
  });

  factory AssignmentSubmissionListItemModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final rawStudentId =
        (json['studentIdInCourse'] ?? json['StudentIdInCourse'])
            ?.toString()
            .trim();
    return AssignmentSubmissionListItemModel(
      submissionId: (json['submissionId'] ?? json['SubmissionId'] ?? '')
          .toString()
          .trim(),
      studentUserId: (json['studentUserId'] ?? json['StudentUserId'] ?? '')
          .toString()
          .trim(),
      studentName: (json['studentName'] ?? json['StudentName'] ?? '')
          .toString()
          .trim(),
      studentIdInCourse: (rawStudentId == null || rawStudentId.isEmpty)
          ? null
          : rawStudentId,
      submissionDate:
          CalendarGridHelper.parseUtcTimestamp(
            json['submissionDate'] ?? json['SubmissionDate'],
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isCheated: _parseBool(json['isCheated'] ?? json['IsCheated']),
      grade: _parseNullableDouble(json['grade'] ?? json['Grade']),
      gradingStatus: GradingStatus.fromNullableString(
        (json['gradingStatus'] ?? json['GradingStatus'])?.toString(),
      ),
    );
  }

  AssignmentSubmissionListItem toEntity() => AssignmentSubmissionListItem(
    submissionId: submissionId,
    studentUserId: studentUserId,
    studentName: studentName,
    studentIdInCourse: studentIdInCourse,
    submissionDate: submissionDate,
    isCheated: isCheated,
    grade: grade,
    gradingStatus: gradingStatus,
  );
}

/// Wire parser for [InstructorSubmissionDetail] (Tier-1 RAM detail payload).
class InstructorSubmissionDetailModel extends InstructorSubmissionDetail {
  const InstructorSubmissionDetailModel({
    required super.submissionId,
    required super.studentUserId,
    required super.studentName,
    super.studentIdInCourse,
    required super.status,
    required super.isLate,
    super.lateDurationMinutes,
    super.grade,
    super.gradingStatus,
    super.gradedAt,
    required super.submissionDate,
    required super.attachments,
    required super.isCheated,
  });

  factory InstructorSubmissionDetailModel.fromJson(Map<String, dynamic> json) {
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
    final rawStudentId =
        (json['studentIdInCourse'] ?? json['StudentIdInCourse'])
            ?.toString()
            .trim();

    return InstructorSubmissionDetailModel(
      submissionId: (json['submissionId'] ?? json['SubmissionId'] ?? '')
          .toString()
          .trim(),
      studentUserId: (json['studentUserId'] ?? json['StudentUserId'] ?? '')
          .toString()
          .trim(),
      studentName: (json['studentName'] ?? json['StudentName'] ?? '')
          .toString()
          .trim(),
      studentIdInCourse: (rawStudentId == null || rawStudentId.isEmpty)
          ? null
          : rawStudentId,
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
      submissionDate:
          CalendarGridHelper.parseUtcTimestamp(
            json['submissionDate'] ?? json['SubmissionDate'],
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      attachments: parsedAttachments,
      isCheated: _parseBool(json['isCheated'] ?? json['IsCheated']),
    );
  }

  InstructorSubmissionDetail toEntity() => InstructorSubmissionDetail(
    submissionId: submissionId,
    studentUserId: studentUserId,
    studentName: studentName,
    studentIdInCourse: studentIdInCourse,
    status: status,
    isLate: isLate,
    lateDurationMinutes: lateDurationMinutes,
    grade: grade,
    gradingStatus: gradingStatus,
    gradedAt: gradedAt,
    submissionDate: submissionDate,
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
    isCheated: isCheated,
  );
}

/// Strictly Tier-1 memory-only wire parser for [PlagiarismReport] (zero Hive serialization).
class PlagiarismReportModel extends PlagiarismReport {
  const PlagiarismReportModel({
    required super.id,
    required super.assignmentSubmissionId,
    required super.confidence,
    required super.category,
    required super.riskScore,
    required super.reportJson,
    required super.isCheated,
  });

  factory PlagiarismReportModel.fromJson(Map<String, dynamic> json) {
    return PlagiarismReportModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      assignmentSubmissionId:
          (json['assignmentSubmissionId'] ??
                  json['AssignmentSubmissionId'] ??
                  '')
              .toString()
              .trim(),
      confidence: _parseDouble(json['confidence'] ?? json['Confidence']),
      category: (json['category'] ?? json['Category'] ?? '').toString().trim(),
      riskScore: _parseDouble(json['riskScore'] ?? json['RiskScore']),
      reportJson: (json['reportJson'] ?? json['ReportJson'] ?? '').toString(),
      isCheated: _parseBool(json['isCheated'] ?? json['IsCheated']),
    );
  }

  PlagiarismReport toEntity() => PlagiarismReport(
    id: id,
    assignmentSubmissionId: assignmentSubmissionId,
    confidence: confidence,
    category: category,
    riskScore: riskScore,
    reportJson: reportJson,
    isCheated: isCheated,
  );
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

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double _parseDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? 0.0;
  return 0.0;
}

double? _parseNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}
