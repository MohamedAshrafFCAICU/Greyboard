import 'package:equatable/equatable.dart';

/// Submission status returned by `SubmissionResponse.Status`.
enum AssignmentSubmissionStatus {
  pending,
  submitted,
  missing;

  static AssignmentSubmissionStatus fromString(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    return switch (normalized) {
      'submitted' => AssignmentSubmissionStatus.submitted,
      'missing' => AssignmentSubmissionStatus.missing,
      _ => AssignmentSubmissionStatus.pending,
    };
  }

  String toWireString() => switch (this) {
    AssignmentSubmissionStatus.pending => 'Pending',
    AssignmentSubmissionStatus.submitted => 'Submitted',
    AssignmentSubmissionStatus.missing => 'Missing',
  };
}

/// Grading status returned by `SubmissionResponse.GradingStatus`.
enum GradingStatus {
  pending,
  graded;

  static GradingStatus? fromNullableString(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return null;
    return switch (normalized) {
      'graded' => GradingStatus.graded,
      _ => GradingStatus.pending,
    };
  }

  String toWireString() => switch (this) {
    GradingStatus.pending => 'Pending',
    GradingStatus.graded => 'Graded',
  };
}

/// File metadata attached to a student assignment submission.
class SubmissionAttachment extends Equatable {
  final String id;
  final String fileName;
  final String fileExtension;
  final int fileSize;
  final DateTime createdOn;

  const SubmissionAttachment({
    required this.id,
    required this.fileName,
    required this.fileExtension,
    required this.fileSize,
    required this.createdOn,
  });

  @override
  List<Object?> get props => [id, fileName, fileExtension, fileSize, createdOn];
}

/// Pure-Dart student own submission snapshot (`GET .../submissions/me` & `POST .../submissions`).
class StudentAssignmentSubmission extends Equatable {
  final String id;
  final String assignmentId;
  final String studentUserId;
  final AssignmentSubmissionStatus status;
  final bool isLate;
  final int? lateDurationMinutes;
  final double? grade;
  final GradingStatus? gradingStatus;
  final DateTime? gradedAt;
  final List<SubmissionAttachment> attachments;
  final DateTime createdOn;

  const StudentAssignmentSubmission({
    required this.id,
    required this.assignmentId,
    required this.studentUserId,
    required this.status,
    required this.isLate,
    this.lateDurationMinutes,
    this.grade,
    this.gradingStatus,
    this.gradedAt,
    required this.attachments,
    required this.createdOn,
  });

  bool get isSubmitted => status == AssignmentSubmissionStatus.submitted;

  bool get isGraded => gradingStatus == GradingStatus.graded;

  @override
  List<Object?> get props => [
    id,
    assignmentId,
    studentUserId,
    status,
    isLate,
    lateDurationMinutes,
    grade,
    gradingStatus,
    gradedAt,
    attachments,
    createdOn,
  ];
}

/// Instructor-facing summary row from `GET .../assignments/{id}/submissions`.
class AssignmentSubmissionListItem extends Equatable {
  final String submissionId;
  final String studentUserId;
  final String studentName;
  final String? studentIdInCourse;
  final DateTime submissionDate;
  final bool isCheated;
  final double? grade;
  final GradingStatus? gradingStatus;

  const AssignmentSubmissionListItem({
    required this.submissionId,
    required this.studentUserId,
    required this.studentName,
    this.studentIdInCourse,
    required this.submissionDate,
    required this.isCheated,
    this.grade,
    this.gradingStatus,
  });

  bool get isGraded => gradingStatus == GradingStatus.graded && grade != null;

  AssignmentSubmissionListItem copyWith({
    bool? isCheated,
    double? grade,
    GradingStatus? gradingStatus,
  }) => AssignmentSubmissionListItem(
    submissionId: submissionId,
    studentUserId: studentUserId,
    studentName: studentName,
    studentIdInCourse: studentIdInCourse,
    submissionDate: submissionDate,
    isCheated: isCheated ?? this.isCheated,
    grade: grade ?? this.grade,
    gradingStatus: gradingStatus ?? this.gradingStatus,
  );

  @override
  List<Object?> get props => [
    submissionId,
    studentUserId,
    studentName,
    studentIdInCourse,
    submissionDate,
    isCheated,
    grade,
    gradingStatus,
  ];
}

/// Instructor-facing detail payload from `GET .../submissions/{submissionId}`.
class InstructorSubmissionDetail extends Equatable {
  final String submissionId;
  final String studentUserId;
  final String studentName;
  final String? studentIdInCourse;
  final AssignmentSubmissionStatus status;
  final bool isLate;
  final int? lateDurationMinutes;
  final double? grade;
  final GradingStatus? gradingStatus;
  final DateTime? gradedAt;
  final DateTime submissionDate;
  final List<SubmissionAttachment> attachments;
  final bool isCheated;

  const InstructorSubmissionDetail({
    required this.submissionId,
    required this.studentUserId,
    required this.studentName,
    this.studentIdInCourse,
    required this.status,
    required this.isLate,
    this.lateDurationMinutes,
    this.grade,
    this.gradingStatus,
    this.gradedAt,
    required this.submissionDate,
    required this.attachments,
    required this.isCheated,
  });

  bool get isGraded => gradingStatus == GradingStatus.graded && grade != null;

  InstructorSubmissionDetail copyWith({
    double? grade,
    GradingStatus? gradingStatus,
    DateTime? gradedAt,
    bool? isCheated,
  }) => InstructorSubmissionDetail(
    submissionId: submissionId,
    studentUserId: studentUserId,
    studentName: studentName,
    studentIdInCourse: studentIdInCourse,
    status: status,
    isLate: isLate,
    lateDurationMinutes: lateDurationMinutes,
    grade: grade ?? this.grade,
    gradingStatus: gradingStatus ?? this.gradingStatus,
    gradedAt: gradedAt ?? this.gradedAt,
    submissionDate: submissionDate,
    attachments: attachments,
    isCheated: isCheated ?? this.isCheated,
  );

  @override
  List<Object?> get props => [
    submissionId,
    studentUserId,
    studentName,
    studentIdInCourse,
    status,
    isLate,
    lateDurationMinutes,
    grade,
    gradingStatus,
    gradedAt,
    submissionDate,
    attachments,
    isCheated,
  ];
}

/// Tier-1 memory-only plagiarism report (`GET .../plagiarism-report`).
class PlagiarismReport extends Equatable {
  final String id;
  final String assignmentSubmissionId;
  final double confidence;
  final String category;
  final double riskScore;
  final String reportJson;
  final bool isCheated;

  const PlagiarismReport({
    required this.id,
    required this.assignmentSubmissionId,
    required this.confidence,
    required this.category,
    required this.riskScore,
    required this.reportJson,
    required this.isCheated,
  });

  PlagiarismReport copyWith({bool? isCheated}) => PlagiarismReport(
    id: id,
    assignmentSubmissionId: assignmentSubmissionId,
    confidence: confidence,
    category: category,
    riskScore: riskScore,
    reportJson: reportJson,
    isCheated: isCheated ?? this.isCheated,
  );

  @override
  List<Object?> get props => [
    id,
    assignmentSubmissionId,
    confidence,
    category,
    riskScore,
    reportJson,
    isCheated,
  ];
}
