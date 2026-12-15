import 'package:equatable/equatable.dart';

import 'attachment_upload_input.dart';
export 'attachment_upload_input.dart';

class CreateAnnouncementInput extends Equatable {
  final String courseId;
  final String title;
  final String content;
  final bool isPinned;
  final bool allowComments;
  final List<AttachmentUploadInput> attachments;

  const CreateAnnouncementInput({
    required this.courseId,
    required this.title,
    required this.content,
    this.isPinned = false,
    this.allowComments = true,
    this.attachments = const [],
  });

  @override
  List<Object?> get props => [
    courseId,
    title,
    content,
    isPinned,
    allowComments,
    attachments,
  ];
}

class UpdateAnnouncementInput extends Equatable {
  final String courseId;
  final String announcementId;
  final String title;
  final String content;
  final bool isPinned;
  final bool allowComments;
  final List<String> removeAttachmentIds;
  final List<AttachmentUploadInput> newAttachments;

  const UpdateAnnouncementInput({
    required this.courseId,
    required this.announcementId,
    required this.title,
    required this.content,
    required this.isPinned,
    required this.allowComments,
    this.removeAttachmentIds = const [],
    this.newAttachments = const [],
  });

  @override
  List<Object?> get props => [
    courseId,
    announcementId,
    title,
    content,
    isPinned,
    allowComments,
    removeAttachmentIds,
    newAttachments,
  ];
}

class CreateCommentInput extends Equatable {
  final String courseId;
  final String announcementId;
  final String content;
  final String? parentCommentId;

  const CreateCommentInput({
    required this.courseId,
    required this.announcementId,
    required this.content,
    this.parentCommentId,
  });

  @override
  List<Object?> get props => [
    courseId,
    announcementId,
    content,
    parentCommentId,
  ];
}

class UpdateCommentInput extends Equatable {
  final String courseId;
  final String announcementId;
  final String commentId;
  final String content;

  const UpdateCommentInput({
    required this.courseId,
    required this.announcementId,
    required this.commentId,
    required this.content,
  });

  @override
  List<Object?> get props => [courseId, announcementId, commentId, content];
}
