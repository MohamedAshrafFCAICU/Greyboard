import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/field_update.dart';
import '../../../../core/utils/localized_field_resolver.dart';
import '../../domain/entities/course_assignment.dart';

class AssignmentAttachmentModel extends AssignmentAttachment {
  static const int currentSchemaVersion = 1;

  const AssignmentAttachmentModel({
    required super.id,
    required super.fileName,
    required super.fileExtension,
    required super.fileSize,
    required super.createdOn,
  });

  factory AssignmentAttachmentModel.fromJson(Map<String, dynamic> json) {
    final fileName = (json['fileName'] ?? json['FileName'] ?? '').toString();
    final rawExt = (json['fileExtension'] ?? json['FileExtension'] ?? '')
        .toString()
        .trim();
    return AssignmentAttachmentModel(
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

  static AssignmentAttachmentModel? fromLocalJson(Map<String, dynamic> json) {
    if (json['_schemaVersion'] != currentSchemaVersion) return null;
    final id = (json['id'] ?? '').toString().trim();
    if (id.isEmpty) return null;
    return AssignmentAttachmentModel(
      id: id,
      fileName: (json['fileName'] ?? '').toString(),
      fileExtension: (json['fileExtension'] ?? '').toString(),
      fileSize: _parseInt(json['fileSize']),
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(json['createdOn']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  factory AssignmentAttachmentModel.fromEntity(AssignmentAttachment entity) =>
      AssignmentAttachmentModel(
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

class CourseAssignmentModel extends CourseAssignment {
  static const int currentSchemaVersion = 1;

  const CourseAssignmentModel({
    required super.id,
    required super.courseId,
    required super.title,
    super.instructions,
    required super.maxPoints,
    required super.dueDate,
    required super.status,
    required super.allowLateSubmission,
    super.latePenaltyPercentagePerDay,
    super.latePenaltyDurationDays,
    required super.checkPlagiarism,
    super.plagiarismRiskThreshold,
    required super.isAutoGraded,
    required super.attachmentCount,
    required super.submissionCount,
    super.attachments,
    required super.createdOn,
    super.isPublishedLocally = false,
  });

  factory CourseAssignmentModel.fromJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
    bool isArabic = false,
  }) {
    final rawAttachments = json['attachments'] ?? json['Attachments'];
    List<AssignmentAttachmentModel>? parsedAttachments;
    if (rawAttachments is List) {
      parsedAttachments = rawAttachments
          .whereType<Map>()
          .map(
            (e) => AssignmentAttachmentModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .where((a) => a.id.isNotEmpty)
          .toList(growable: false);
    }

    final rawAttachmentCount =
        json['attachmentCount'] ?? json['AttachmentCount'];
    final attachmentCount = rawAttachmentCount != null
        ? _parseInt(rawAttachmentCount)
        : (parsedAttachments?.length ?? 0);

    final rawCourseId = (json['courseId'] ?? json['CourseId'] ?? '')
        .toString()
        .trim();
    final resolvedInstructions = LocalizedFieldResolver.resolve(
      json,
      'instructions',
      isArabic: isArabic,
    );

    return CourseAssignmentModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      courseId: rawCourseId.isNotEmpty ? rawCourseId : fallbackCourseId.trim(),
      title: LocalizedFieldResolver.resolve(json, 'title', isArabic: isArabic),
      instructions: resolvedInstructions.isEmpty ? null : resolvedInstructions,
      maxPoints: _parseDouble(json['maxPoints'] ?? json['MaxPoints']),
      dueDate:
          CalendarGridHelper.parseUtcTimestamp(
            json['dueDate'] ?? json['DueDate'],
          ) ??
          DateTime.now().toUtc(),
      status: AssignmentStatus.fromString(
        (json['status'] ?? json['Status'])?.toString(),
      ),
      allowLateSubmission: _parseBool(
        json['allowLateSubmission'] ?? json['AllowLateSubmission'],
      ),
      latePenaltyPercentagePerDay: _parseNullableDouble(
        json['latePenaltyPercentagePerDay'] ??
            json['LatePenaltyPercentagePerDay'],
      ),
      latePenaltyDurationDays: _parseNullableInt(
        json['latePenaltyDurationDays'] ?? json['LatePenaltyDurationDays'],
      ),
      checkPlagiarism: _parseBool(
        json['checkPlagiarism'] ?? json['CheckPlagiarism'],
      ),
      plagiarismRiskThreshold: _parseNullableDouble(
        json['plagiarismRiskThreshold'] ?? json['PlagiarismRiskThreshold'],
      ),
      isAutoGraded: _parseBool(json['isAutoGraded'] ?? json['IsAutoGraded']),
      attachmentCount: attachmentCount,
      submissionCount: _parseInt(
        json['submissionCount'] ?? json['SubmissionCount'],
      ),
      attachments: parsedAttachments,
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(
            json['createdOn'] ?? json['CreatedOn'],
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isPublishedLocally: _parseBool(
        json['isPublished'] ?? json['IsPublished'],
      ),
    );
  }

  static CourseAssignmentModel? fromLocalJson(Map<String, dynamic> json) {
    if (json['_schemaVersion'] != currentSchemaVersion) return null;
    final id = (json['id'] ?? '').toString().trim();
    final courseId = (json['courseId'] ?? '').toString().trim();
    if (id.isEmpty || courseId.isEmpty) return null;

    final rawAttachments = json['attachments'];
    List<AssignmentAttachmentModel>? parsedAttachments;
    if (rawAttachments is List) {
      parsedAttachments = rawAttachments
          .whereType<Map>()
          .map(
            (e) => AssignmentAttachmentModel.fromLocalJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .whereType<AssignmentAttachmentModel>()
          .toList(growable: false);
    }

    final rawInstructions = json['instructions']?.toString();

    return CourseAssignmentModel(
      id: id,
      courseId: courseId,
      title: (json['title'] ?? '').toString(),
      instructions: (rawInstructions == null || rawInstructions.isEmpty)
          ? null
          : rawInstructions,
      maxPoints: _parseDouble(json['maxPoints']),
      dueDate:
          CalendarGridHelper.parseUtcTimestamp(json['dueDate']) ??
          DateTime.now().toUtc(),
      status: AssignmentStatus.fromString(json['status']?.toString()),
      allowLateSubmission: _parseBool(json['allowLateSubmission']),
      latePenaltyPercentagePerDay: _parseNullableDouble(
        json['latePenaltyPercentagePerDay'],
      ),
      latePenaltyDurationDays: _parseNullableInt(
        json['latePenaltyDurationDays'],
      ),
      checkPlagiarism: _parseBool(json['checkPlagiarism']),
      plagiarismRiskThreshold: _parseNullableDouble(
        json['plagiarismRiskThreshold'],
      ),
      isAutoGraded: _parseBool(json['isAutoGraded']),
      attachmentCount: _parseInt(json['attachmentCount']),
      submissionCount: _parseInt(json['submissionCount']),
      attachments: parsedAttachments,
      createdOn:
          CalendarGridHelper.parseUtcTimestamp(json['createdOn']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isPublishedLocally: _parseBool(json['isPublishedLocally']),
    );
  }

  factory CourseAssignmentModel.fromEntity(CourseAssignment entity) {
    return CourseAssignmentModel(
      id: entity.id,
      courseId: entity.courseId,
      title: entity.title,
      instructions: entity.instructions,
      maxPoints: entity.maxPoints,
      dueDate: entity.dueDate,
      status: entity.status,
      allowLateSubmission: entity.allowLateSubmission,
      latePenaltyPercentagePerDay: entity.latePenaltyPercentagePerDay,
      latePenaltyDurationDays: entity.latePenaltyDurationDays,
      checkPlagiarism: entity.checkPlagiarism,
      plagiarismRiskThreshold: entity.plagiarismRiskThreshold,
      isAutoGraded: entity.isAutoGraded,
      attachmentCount: entity.attachmentCount,
      submissionCount: entity.submissionCount,
      attachments: entity.attachments
          ?.map(AssignmentAttachmentModel.fromEntity)
          .toList(growable: false),
      createdOn: entity.createdOn,
      isPublishedLocally: entity.isPublishedLocally,
    );
  }

  CourseAssignmentModel copyWithModel({
    FieldUpdate<String?>? instructions,
    FieldUpdate<double?>? latePenaltyPercentagePerDay,
    FieldUpdate<int?>? latePenaltyDurationDays,
    FieldUpdate<double?>? plagiarismRiskThreshold,
    int? attachmentCount,
    int? submissionCount,
    FieldUpdate<List<AssignmentAttachment>?>? attachments,
    bool? isPublishedLocally,
  }) {
    return CourseAssignmentModel(
      id: id,
      courseId: courseId,
      title: title,
      instructions: instructions != null
          ? instructions.value
          : this.instructions,
      maxPoints: maxPoints,
      dueDate: dueDate,
      status: status,
      allowLateSubmission: allowLateSubmission,
      latePenaltyPercentagePerDay: latePenaltyPercentagePerDay != null
          ? latePenaltyPercentagePerDay.value
          : this.latePenaltyPercentagePerDay,
      latePenaltyDurationDays: latePenaltyDurationDays != null
          ? latePenaltyDurationDays.value
          : this.latePenaltyDurationDays,
      checkPlagiarism: checkPlagiarism,
      plagiarismRiskThreshold: plagiarismRiskThreshold != null
          ? plagiarismRiskThreshold.value
          : this.plagiarismRiskThreshold,
      isAutoGraded: isAutoGraded,
      attachmentCount: attachmentCount ?? this.attachmentCount,
      submissionCount: submissionCount ?? this.submissionCount,
      attachments: attachments != null ? attachments.value : this.attachments,
      createdOn: createdOn,
      isPublishedLocally: isPublishedLocally ?? this.isPublishedLocally,
    );
  }

  CourseAssignment toEntity() => CourseAssignment(
    id: id,
    courseId: courseId,
    title: title,
    instructions: instructions,
    maxPoints: maxPoints,
    dueDate: dueDate,
    status: status,
    allowLateSubmission: allowLateSubmission,
    latePenaltyPercentagePerDay: latePenaltyPercentagePerDay,
    latePenaltyDurationDays: latePenaltyDurationDays,
    checkPlagiarism: checkPlagiarism,
    plagiarismRiskThreshold: plagiarismRiskThreshold,
    isAutoGraded: isAutoGraded,
    attachmentCount: attachmentCount,
    submissionCount: submissionCount,
    attachments: attachments
        ?.map(
          (a) => AssignmentAttachment(
            id: a.id,
            fileName: a.fileName,
            fileExtension: a.fileExtension,
            fileSize: a.fileSize,
            createdOn: a.createdOn,
          ),
        )
        .toList(growable: false),
    createdOn: createdOn,
    isPublishedLocally: isPublishedLocally,
  );

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'courseId': courseId,
    'title': title,
    if (instructions != null) 'instructions': instructions,
    'maxPoints': maxPoints,
    'dueDate': dueDate.toUtc().toIso8601String(),
    'status': status.toWireString(),
    'allowLateSubmission': allowLateSubmission,
    if (latePenaltyPercentagePerDay != null)
      'latePenaltyPercentagePerDay': latePenaltyPercentagePerDay,
    if (latePenaltyDurationDays != null)
      'latePenaltyDurationDays': latePenaltyDurationDays,
    'checkPlagiarism': checkPlagiarism,
    if (plagiarismRiskThreshold != null)
      'plagiarismRiskThreshold': plagiarismRiskThreshold,
    'isAutoGraded': isAutoGraded,
    'attachmentCount': attachmentCount,
    'submissionCount': submissionCount,
    if (attachments != null)
      'attachments': attachments!
          .map((a) => AssignmentAttachmentModel.fromEntity(a).toLocalJson())
          .toList(growable: false),
    'createdOn': createdOn.toUtc().toIso8601String(),
    if (isPublishedLocally) 'isPublishedLocally': isPublishedLocally,
  };
}

bool _parseBool(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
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
