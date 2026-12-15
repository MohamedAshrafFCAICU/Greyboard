import '../../../../core/utils/field_update.dart';
import '../../../../core/utils/localized_field_resolver.dart';
import '../../domain/entities/course_announcement.dart';
import 'announcement_attachment_model.dart';

class AnnouncementModel extends CourseAnnouncement {
  static const int currentSchemaVersion = 1;

  const AnnouncementModel({
    required super.id,
    required super.courseId,
    required super.createdByUserId,
    required super.createdByName,
    required super.title,
    required super.content,
    required super.isPinned,
    required super.allowComments,
    required super.isEdited,
    required super.commentCount,
    required super.attachmentCount,
    required super.createdOn,
    super.attachments,
  });

  factory AnnouncementModel.fromJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
    bool isArabic = false,
  }) {
    final rawAttachments = json['attachments'] ?? json['Attachments'];
    List<AnnouncementAttachmentModel>? parsedAttachments;
    if (rawAttachments is List) {
      parsedAttachments = rawAttachments
          .whereType<Map>()
          .map(
            (e) => AnnouncementAttachmentModel.fromJson(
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

    return AnnouncementModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      courseId: rawCourseId.isNotEmpty ? rawCourseId : fallbackCourseId.trim(),
      createdByUserId:
          (json['createdByUserId'] ?? json['CreatedByUserId'] ?? '')
              .toString()
              .trim(),
      createdByName: (json['createdByName'] ?? json['CreatedByName'] ?? '')
          .toString(),
      title: LocalizedFieldResolver.resolve(json, 'title', isArabic: isArabic),
      content: LocalizedFieldResolver.resolve(
        json,
        'content',
        isArabic: isArabic,
      ),
      isPinned: _parseBool(json['isPinned'] ?? json['IsPinned']),
      allowComments: _parseBool(
        json['allowComments'] ?? json['AllowComments'],
        fallback: true,
      ),
      isEdited: _parseBool(json['isEdited'] ?? json['IsEdited']),
      commentCount: _parseInt(json['commentCount'] ?? json['CommentCount']),
      attachmentCount: attachmentCount,
      createdOn: _parseUtcDate(json['createdOn'] ?? json['CreatedOn']),
      attachments: parsedAttachments,
    );
  }

  static AnnouncementModel? fromLocalJson(Map<String, dynamic> json) {
    if (json['_schemaVersion'] != currentSchemaVersion) return null;
    final id = (json['id'] ?? '').toString().trim();
    final courseId = (json['courseId'] ?? '').toString().trim();
    if (id.isEmpty || courseId.isEmpty) return null;

    final rawAttachments = json['attachments'];
    List<AnnouncementAttachmentModel>? parsedAttachments;
    if (rawAttachments is List) {
      parsedAttachments = rawAttachments
          .whereType<Map>()
          .map(
            (e) => AnnouncementAttachmentModel.fromLocalJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .whereType<AnnouncementAttachmentModel>()
          .toList(growable: false);
    }

    return AnnouncementModel(
      id: id,
      courseId: courseId,
      createdByUserId: (json['createdByUserId'] ?? '').toString().trim(),
      createdByName: (json['createdByName'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      isPinned: _parseBool(json['isPinned']),
      allowComments: _parseBool(json['allowComments'], fallback: true),
      isEdited: _parseBool(json['isEdited']),
      commentCount: _parseInt(json['commentCount']),
      attachmentCount: _parseInt(json['attachmentCount']),
      createdOn: _parseUtcDate(json['createdOn']),
      attachments: parsedAttachments,
    );
  }

  factory AnnouncementModel.fromEntity(CourseAnnouncement entity) {
    return AnnouncementModel(
      id: entity.id,
      courseId: entity.courseId,
      createdByUserId: entity.createdByUserId,
      createdByName: entity.createdByName,
      title: entity.title,
      content: entity.content,
      isPinned: entity.isPinned,
      allowComments: entity.allowComments,
      isEdited: entity.isEdited,
      commentCount: entity.commentCount,
      attachmentCount: entity.attachmentCount,
      createdOn: entity.createdOn,
      attachments: entity.attachments
          ?.map(
            (a) => AnnouncementAttachmentModel(
              id: a.id,
              fileName: a.fileName,
              fileExtension: a.fileExtension,
              fileSize: a.fileSize,
              createdOn: a.createdOn,
            ),
          )
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'courseId': courseId,
    'createdByUserId': createdByUserId,
    'createdByName': createdByName,
    'title': title,
    'content': content,
    'isPinned': isPinned,
    'allowComments': allowComments,
    'isEdited': isEdited,
    'commentCount': commentCount,
    'attachmentCount': attachmentCount,
    'createdOn': createdOn.toUtc().toIso8601String(),
    if (attachments != null)
      'attachments': attachments!
          .map(
            (a) => AnnouncementAttachmentModel(
              id: a.id,
              fileName: a.fileName,
              fileExtension: a.fileExtension,
              fileSize: a.fileSize,
              createdOn: a.createdOn,
            ).toLocalJson(),
          )
          .toList(growable: false),
  };

  AnnouncementModel copyWithModel({
    int? commentCount,
    FieldUpdate<List<AnnouncementAttachmentModel>?>? attachments,
  }) {
    return AnnouncementModel(
      id: id,
      courseId: courseId,
      createdByUserId: createdByUserId,
      createdByName: createdByName,
      title: title,
      content: content,
      isPinned: isPinned,
      allowComments: allowComments,
      isEdited: isEdited,
      commentCount: commentCount ?? this.commentCount,
      attachmentCount: attachmentCount,
      createdOn: createdOn,
      attachments: attachments != null ? attachments.value : this.attachments,
    );
  }

  CourseAnnouncement toEntity() => CourseAnnouncement(
    id: id,
    courseId: courseId,
    createdByUserId: createdByUserId,
    createdByName: createdByName,
    title: title,
    content: content,
    isPinned: isPinned,
    allowComments: allowComments,
    isEdited: isEdited,
    commentCount: commentCount,
    attachmentCount: attachmentCount,
    createdOn: createdOn,
    attachments: attachments != null ? List.unmodifiable(attachments!) : null,
  );

  static bool _parseBool(dynamic raw, {bool fallback = false}) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }

  static int _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '') ?? 0;
  }

  static DateTime _parseUtcDate(dynamic raw) {
    if (raw is DateTime) return raw.toUtc();
    final str = raw?.toString().trim() ?? '';
    if (str.isEmpty) {
      return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    }
    final hasZone =
        str.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(str);
    final normalized = hasZone ? str : '${str}Z';
    return DateTime.tryParse(normalized)?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}
