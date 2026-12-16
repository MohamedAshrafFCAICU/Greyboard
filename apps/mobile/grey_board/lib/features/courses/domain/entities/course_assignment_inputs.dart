import 'package:equatable/equatable.dart';

import 'attachment_upload_input.dart';

/// Input payload for `POST /api/course/{courseId}/assignments`.
class CreateAssignmentInput extends Equatable {
  final String courseId;
  final String title;
  final String? instructions;
  final DateTime dueDateUtc;
  final double maxPoints;
  final bool allowLateSubmission;
  final int? latePenaltyDurationDays;
  final double? latePenaltyPercentagePerDay;
  final bool checkPlagiarism;
  final double? plagiarismRiskThreshold;
  final bool isAutoGraded;
  final List<AttachmentUploadInput> attachments;

  const CreateAssignmentInput({
    required this.courseId,
    required this.title,
    this.instructions,
    required this.dueDateUtc,
    required this.maxPoints,
    this.allowLateSubmission = false,
    this.latePenaltyDurationDays,
    this.latePenaltyPercentagePerDay,
    this.checkPlagiarism = false,
    this.plagiarismRiskThreshold,
    this.isAutoGraded = false,
    this.attachments = const <AttachmentUploadInput>[],
  });

  @override
  List<Object?> get props => [
    courseId,
    title,
    instructions,
    dueDateUtc,
    maxPoints,
    allowLateSubmission,
    latePenaltyDurationDays,
    latePenaltyPercentagePerDay,
    checkPlagiarism,
    plagiarismRiskThreshold,
    isAutoGraded,
    attachments,
  ];
}

/// Input payload for `PUT /api/course/{courseId}/assignments/{assignmentId}`.
class UpdateAssignmentInput extends Equatable {
  final String courseId;
  final String assignmentId;
  final String title;
  final String? instructions;
  final DateTime dueDateUtc;
  final double maxPoints;
  final bool allowLateSubmission;
  final int? latePenaltyDurationDays;
  final double? latePenaltyPercentagePerDay;
  final bool checkPlagiarism;
  final double? plagiarismRiskThreshold;
  final bool isAutoGraded;
  final List<String> removeAttachmentIds;
  final List<AttachmentUploadInput> newAttachments;

  const UpdateAssignmentInput({
    required this.courseId,
    required this.assignmentId,
    required this.title,
    this.instructions,
    required this.dueDateUtc,
    required this.maxPoints,
    this.allowLateSubmission = false,
    this.latePenaltyDurationDays,
    this.latePenaltyPercentagePerDay,
    this.checkPlagiarism = false,
    this.plagiarismRiskThreshold,
    this.isAutoGraded = false,
    this.removeAttachmentIds = const <String>[],
    this.newAttachments = const <AttachmentUploadInput>[],
  });

  @override
  List<Object?> get props => [
    courseId,
    assignmentId,
    title,
    instructions,
    dueDateUtc,
    maxPoints,
    allowLateSubmission,
    latePenaltyDurationDays,
    latePenaltyPercentagePerDay,
    checkPlagiarism,
    plagiarismRiskThreshold,
    isAutoGraded,
    removeAttachmentIds,
    newAttachments,
  ];
}

/// Input payload for `POST /api/course/{courseId}/assignments/{assignmentId}/submissions`.
class SubmitAssignmentInput extends Equatable {
  final String courseId;
  final String assignmentId;
  final List<AttachmentUploadInput> files;

  const SubmitAssignmentInput({
    required this.courseId,
    required this.assignmentId,
    required this.files,
  });

  @override
  List<Object?> get props => [courseId, assignmentId, files];
}

/// Input payload for `PUT /api/course/{courseId}/grades/assignment/{assignmentId}/submissions/{submissionId}/grade`.
class GradeAssignmentSubmissionInput extends Equatable {
  final String courseId;
  final String assignmentId;
  final String submissionId;
  final double score;

  const GradeAssignmentSubmissionInput({
    required this.courseId,
    required this.assignmentId,
    required this.submissionId,
    required this.score,
  });

  @override
  List<Object?> get props => [courseId, assignmentId, submissionId, score];
}

/// Input payload for `PUT /api/course/{courseId}/assignments/{assignmentId}/submissions/{submissionId}/plagiarism-status`.
class UpdatePlagiarismStatusInput extends Equatable {
  final String courseId;
  final String assignmentId;
  final String submissionId;
  final bool isCheated;

  const UpdatePlagiarismStatusInput({
    required this.courseId,
    required this.assignmentId,
    required this.submissionId,
    required this.isCheated,
  });

  @override
  List<Object?> get props => [courseId, assignmentId, submissionId, isCheated];
}
