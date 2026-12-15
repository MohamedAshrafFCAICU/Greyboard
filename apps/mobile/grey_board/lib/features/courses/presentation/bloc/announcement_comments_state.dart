import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/announcement_comment.dart';

enum AnnouncementCommentsStatus { initial, loading, loaded, error }

class AnnouncementCommentsState extends Equatable {
  final AnnouncementCommentsStatus status;
  final List<AnnouncementComment> comments;
  final String currentUserId;
  final bool isRefreshing;
  final bool isSubmitting;
  final Set<String> busyCommentIds;

  /// Top-level root comment IDs currently expanded beyond their default
  /// 1-reply preview (`empty` = all threads collapsed by default).
  final Set<String> expandedThreadIds;
  final AnnouncementComment? replyingTo;
  final AnnouncementComment? editingComment;
  final bool accessRevoked;
  final String? actionError;
  final DateTime? actionTimestamp;

  const AnnouncementCommentsState({
    this.status = AnnouncementCommentsStatus.initial,
    this.comments = const [],
    this.currentUserId = '',
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.busyCommentIds = const {},
    this.expandedThreadIds = const {},
    this.replyingTo,
    this.editingComment,
    this.accessRevoked = false,
    this.actionError,
    this.actionTimestamp,
  });

  AnnouncementCommentsState copyWith({
    AnnouncementCommentsStatus? status,
    List<AnnouncementComment>? comments,
    String? currentUserId,
    bool? isRefreshing,
    bool? isSubmitting,
    Set<String>? busyCommentIds,
    Set<String>? expandedThreadIds,
    FieldUpdate<AnnouncementComment?>? replyingTo,
    FieldUpdate<AnnouncementComment?>? editingComment,
    bool? accessRevoked,
    FieldUpdate<String?>? actionError,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return AnnouncementCommentsState(
      status: status ?? this.status,
      comments: comments ?? this.comments,
      currentUserId: currentUserId ?? this.currentUserId,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      busyCommentIds: busyCommentIds ?? this.busyCommentIds,
      expandedThreadIds: expandedThreadIds ?? this.expandedThreadIds,
      replyingTo: replyingTo != null ? replyingTo.value : this.replyingTo,
      editingComment: editingComment != null
          ? editingComment.value
          : this.editingComment,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  @override
  List<Object?> get props => [
    status,
    comments,
    currentUserId,
    isRefreshing,
    isSubmitting,
    busyCommentIds,
    expandedThreadIds,
    replyingTo,
    editingComment,
    accessRevoked,
    actionError,
    actionTimestamp,
  ];
}
