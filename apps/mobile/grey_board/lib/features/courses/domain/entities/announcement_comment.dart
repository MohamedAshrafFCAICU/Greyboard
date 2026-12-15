import 'package:equatable/equatable.dart';

/// Pure-Dart domain entity representing a threaded announcement comment
/// (`AnnouncementCommentResponse`).
class AnnouncementComment extends Equatable {
  final String id;
  final String announcementId;
  final String userId;
  final String createdByName;
  final String? parentCommentId;
  final String content;
  final bool isPinned;
  final bool isEdited;
  final DateTime createdOn;
  final List<AnnouncementComment> replies;

  const AnnouncementComment({
    required this.id,
    required this.announcementId,
    required this.userId,
    required this.createdByName,
    this.parentCommentId,
    required this.content,
    required this.isPinned,
    required this.isEdited,
    required this.createdOn,
    this.replies = const [],
  });

  /// Returns `1` + total recursive descendant reply count (matching backend
  /// `SoftDeleteCommentAndReplies` semantics).
  int get totalNodeCount {
    var count = 1;
    for (final reply in replies) {
      count += reply.totalNodeCount;
    }
    return count;
  }

  AnnouncementComment copyWith({
    String? id,
    String? announcementId,
    String? userId,
    String? createdByName,
    String? parentCommentId,
    String? content,
    bool? isPinned,
    bool? isEdited,
    DateTime? createdOn,
    List<AnnouncementComment>? replies,
  }) {
    return AnnouncementComment(
      id: id ?? this.id,
      announcementId: announcementId ?? this.announcementId,
      userId: userId ?? this.userId,
      createdByName: createdByName ?? this.createdByName,
      parentCommentId: parentCommentId ?? this.parentCommentId,
      content: content ?? this.content,
      isPinned: isPinned ?? this.isPinned,
      isEdited: isEdited ?? this.isEdited,
      createdOn: createdOn ?? this.createdOn,
      replies: replies ?? this.replies,
    );
  }

  @override
  List<Object?> get props => [
    id,
    announcementId,
    userId,
    createdByName,
    parentCommentId,
    content,
    isPinned,
    isEdited,
    createdOn,
    replies,
  ];
}
