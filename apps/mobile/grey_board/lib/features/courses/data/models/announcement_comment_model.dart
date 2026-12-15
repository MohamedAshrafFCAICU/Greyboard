import '../../domain/entities/announcement_comment.dart';

class AnnouncementCommentModel extends AnnouncementComment {
  const AnnouncementCommentModel({
    required super.id,
    required super.announcementId,
    required super.userId,
    required super.createdByName,
    super.parentCommentId,
    required super.content,
    required super.isPinned,
    required super.isEdited,
    required super.createdOn,
    super.replies = const [],
  });

  factory AnnouncementCommentModel.fromJson(Map<String, dynamic> json) {
    final rawReplies = json['replies'] ?? json['Replies'];
    final replies = rawReplies is List
        ? rawReplies
              .whereType<Map>()
              .map(
                (r) => AnnouncementCommentModel.fromJson(
                  Map<String, dynamic>.from(r),
                ),
              )
              .toList(growable: false)
        : const <AnnouncementCommentModel>[];

    final rawParent = json['parentCommentId'] ?? json['ParentCommentId'];
    final parentStr = rawParent?.toString().trim();

    return AnnouncementCommentModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      announcementId: (json['announcementId'] ?? json['AnnouncementId'] ?? '')
          .toString()
          .trim(),
      userId: (json['userId'] ?? json['UserId'] ?? '').toString().trim(),
      createdByName: (json['createdByName'] ?? json['CreatedByName'] ?? '')
          .toString(),
      parentCommentId: (parentStr == null || parentStr.isEmpty)
          ? null
          : parentStr,
      content: (json['content'] ?? json['Content'] ?? '').toString(),
      isPinned: _parseBool(json['isPinned'] ?? json['IsPinned']),
      isEdited: _parseBool(json['isEdited'] ?? json['IsEdited']),
      createdOn: _parseUtcDate(json['createdOn'] ?? json['CreatedOn']),
      replies: List<AnnouncementComment>.unmodifiable(replies),
    );
  }

  factory AnnouncementCommentModel.fromEntity(AnnouncementComment entity) {
    return AnnouncementCommentModel(
      id: entity.id,
      announcementId: entity.announcementId,
      userId: entity.userId,
      createdByName: entity.createdByName,
      parentCommentId: entity.parentCommentId,
      content: entity.content,
      isPinned: entity.isPinned,
      isEdited: entity.isEdited,
      createdOn: entity.createdOn,
      replies: List<AnnouncementComment>.unmodifiable(
        entity.replies
            .map(AnnouncementCommentModel.fromEntity)
            .toList(growable: false),
      ),
    );
  }

  static AnnouncementCommentModel? fromLocalJson(Map<String, dynamic> json) {
    final model = AnnouncementCommentModel.fromJson(json);
    if (model.id.isEmpty) return null;
    return model;
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    'id': id,
    'announcementId': announcementId,
    'userId': userId,
    'createdByName': createdByName,
    'parentCommentId': parentCommentId,
    'content': content,
    'isPinned': isPinned,
    'isEdited': isEdited,
    'createdOn': createdOn.toUtc().toIso8601String(),
    'replies': replies
        .map((r) => AnnouncementCommentModel.fromEntity(r).toLocalJson())
        .toList(growable: false),
  };

  AnnouncementComment toEntity() => AnnouncementComment(
    id: id,
    announcementId: announcementId,
    userId: userId,
    createdByName: createdByName,
    parentCommentId: parentCommentId,
    content: content,
    isPinned: isPinned,
    isEdited: isEdited,
    createdOn: createdOn,
    replies: List<AnnouncementComment>.unmodifiable(replies),
  );

  static bool _parseBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return false;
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
