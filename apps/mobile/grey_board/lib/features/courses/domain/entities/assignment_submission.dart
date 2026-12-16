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
