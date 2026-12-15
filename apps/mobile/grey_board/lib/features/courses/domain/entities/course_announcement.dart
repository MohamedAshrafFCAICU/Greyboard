import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import 'announcement_attachment.dart';

/// Pure-Dart domain entity representing a course announcement
/// (`AnnouncementListItemResponse` / `AnnouncementDetailResponse`).
class CourseAnnouncement extends Equatable {
  final String id;
  final String courseId;
  final String createdByUserId;
  final String createdByName;
  final String title;
  final String content;
  final bool isPinned;
  final bool allowComments;
  final bool isEdited;
  final int commentCount;
  final int attachmentCount;
  final DateTime createdOn;

  /// Populated when full announcement detail is fetched (or returned by POST/PUT).
  /// `null` indicates attachment metadata has not yet been fetched for a collapsed post.
  final List<AnnouncementAttachment>? attachments;

  const CourseAnnouncement({
    required this.id,
    required this.courseId,
    required this.createdByUserId,
    required this.createdByName,
    required this.title,
    required this.content,
    required this.isPinned,
    required this.allowComments,
    required this.isEdited,
    required this.commentCount,
    required this.attachmentCount,
    required this.createdOn,
    this.attachments,
  });

  bool get hasAttachments => attachmentCount > 0;

  bool get needsDetailFetchForAttachments =>
      attachmentCount > 0 && attachments == null;

  CourseAnnouncement copyWith({
    String? id,
    String? courseId,
    String? createdByUserId,
    String? createdByName,
    String? title,
    String? content,
    bool? isPinned,
    bool? allowComments,
    bool? isEdited,
    int? commentCount,
    int? attachmentCount,
    DateTime? createdOn,
    FieldUpdate<List<AnnouncementAttachment>?>? attachments,
  }) {
    return CourseAnnouncement(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      createdByName: createdByName ?? this.createdByName,
      title: title ?? this.title,
      content: content ?? this.content,
      isPinned: isPinned ?? this.isPinned,
      allowComments: allowComments ?? this.allowComments,
      isEdited: isEdited ?? this.isEdited,
      commentCount: commentCount ?? this.commentCount,
      attachmentCount: attachmentCount ?? this.attachmentCount,
      createdOn: createdOn ?? this.createdOn,
      attachments: attachments != null ? attachments.value : this.attachments,
    );
  }

  @override
  List<Object?> get props => [
    id,
    courseId,
    createdByUserId,
    createdByName,
    title,
    content,
    isPinned,
    allowComments,
    isEdited,
    commentCount,
    attachmentCount,
    createdOn,
    attachments,
  ];
}
