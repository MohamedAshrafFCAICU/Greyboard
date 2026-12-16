import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';

/// Lifecycle status of a course assignment (`AssignmentStatus` enum on backend).
enum AssignmentStatus {
  pending,
  launched;

  static AssignmentStatus fromString(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    return switch (normalized) {
      'launched' => AssignmentStatus.launched,
      _ => AssignmentStatus.pending,
    };
  }

  String toWireString() => switch (this) {
    AssignmentStatus.pending => 'Pending',
    AssignmentStatus.launched => 'Launched',
  };
}

/// Pure-Dart attachment metadata attached to an assignment prompt.
class AssignmentAttachment extends Equatable {
  final String id;
  final String fileName;
  final String fileExtension;
  final int fileSize;
  final DateTime createdOn;

  const AssignmentAttachment({
    required this.id,
    required this.fileName,
    required this.fileExtension,
    required this.fileSize,
    required this.createdOn,
  });

  @override
  List<Object?> get props => [id, fileName, fileExtension, fileSize, createdOn];
}

/// Pure-Dart entity representing a course assignment (list item or hydrated detail).
class CourseAssignment extends Equatable {
  final String id;
  final String courseId;
  final String title;
  final String? instructions;
  final double maxPoints;
  final DateTime dueDate;
  final AssignmentStatus status;
  final bool allowLateSubmission;
  final double? latePenaltyPercentagePerDay;
  final int? latePenaltyDurationDays;
  final bool checkPlagiarism;
  final double? plagiarismRiskThreshold;
  final bool isAutoGraded;
  final int attachmentCount;
  final int submissionCount;
  final List<AssignmentAttachment>? attachments;
  final DateTime createdOn;
  final bool isPublishedLocally;

  const CourseAssignment({
    required this.id,
    required this.courseId,
    required this.title,
    this.instructions,
    required this.maxPoints,
    required this.dueDate,
    required this.status,
    required this.allowLateSubmission,
    this.latePenaltyPercentagePerDay,
    this.latePenaltyDurationDays,
    required this.checkPlagiarism,
    this.plagiarismRiskThreshold,
    required this.isAutoGraded,
    required this.attachmentCount,
    required this.submissionCount,
    this.attachments,
    required this.createdOn,
    this.isPublishedLocally = false,
  });

  bool get hasHydratedDetail => attachments != null;

  bool isPastDueAt(DateTime nowUtc) => nowUtc.isAfter(dueDate);

  DateTime? get lateDeadlineUtc {
    if (!allowLateSubmission || latePenaltyDurationDays == null) {
      return null;
    }
    return dueDate.add(Duration(days: latePenaltyDurationDays!));
  }

  bool isWithinLateWindowAt(DateTime nowUtc) {
    if (!isPastDueAt(nowUtc)) return false;
    final lateEnd = lateDeadlineUtc;
    if (lateEnd == null) return allowLateSubmission;
    return !nowUtc.isAfter(lateEnd);
  }

  CourseAssignment copyWith({
    String? id,
    String? courseId,
    String? title,
    FieldUpdate<String?>? instructions,
    double? maxPoints,
    DateTime? dueDate,
    AssignmentStatus? status,
    bool? allowLateSubmission,
    FieldUpdate<double?>? latePenaltyPercentagePerDay,
    FieldUpdate<int?>? latePenaltyDurationDays,
    bool? checkPlagiarism,
    FieldUpdate<double?>? plagiarismRiskThreshold,
    bool? isAutoGraded,
    int? attachmentCount,
    int? submissionCount,
    FieldUpdate<List<AssignmentAttachment>?>? attachments,
    DateTime? createdOn,
    bool? isPublishedLocally,
  }) {
    return CourseAssignment(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      title: title ?? this.title,
      instructions: instructions != null
          ? instructions.value
          : this.instructions,
      maxPoints: maxPoints ?? this.maxPoints,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      allowLateSubmission: allowLateSubmission ?? this.allowLateSubmission,
      latePenaltyPercentagePerDay: latePenaltyPercentagePerDay != null
          ? latePenaltyPercentagePerDay.value
          : this.latePenaltyPercentagePerDay,
      latePenaltyDurationDays: latePenaltyDurationDays != null
          ? latePenaltyDurationDays.value
          : this.latePenaltyDurationDays,
      checkPlagiarism: checkPlagiarism ?? this.checkPlagiarism,
      plagiarismRiskThreshold: plagiarismRiskThreshold != null
          ? plagiarismRiskThreshold.value
          : this.plagiarismRiskThreshold,
      isAutoGraded: isAutoGraded ?? this.isAutoGraded,
      attachmentCount: attachmentCount ?? this.attachmentCount,
      submissionCount: submissionCount ?? this.submissionCount,
      attachments: attachments != null ? attachments.value : this.attachments,
      createdOn: createdOn ?? this.createdOn,
      isPublishedLocally: isPublishedLocally ?? this.isPublishedLocally,
    );
  }

  @override
  List<Object?> get props => [
    id,
    courseId,
    title,
    instructions,
    maxPoints,
    dueDate,
    status,
    allowLateSubmission,
    latePenaltyPercentagePerDay,
    latePenaltyDurationDays,
    checkPlagiarism,
    plagiarismRiskThreshold,
    isAutoGraded,
    attachmentCount,
    submissionCount,
    attachments,
    createdOn,
    isPublishedLocally,
  ];
}
