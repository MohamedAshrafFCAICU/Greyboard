import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../entities/announcement_comment.dart';
import '../entities/announcement_inputs.dart';
import '../entities/course_announcement.dart';

/// Broadcast payload emitted when a course's announcement list cache updates.
class AnnouncementsCacheUpdate extends Equatable {
  final String courseId;
  final List<CourseAnnouncement> items;

  const AnnouncementsCacheUpdate({required this.courseId, required this.items});

  @override
  List<Object?> get props => [courseId, items];
}

/// Synchronous 0ms cache snapshot for a course's announcements (`announcements_box`).
class AnnouncementsCacheSnapshot extends Equatable {
  final List<CourseAnnouncement> items;
  final bool isHydrated;

  const AnnouncementsCacheSnapshot({
    required this.items,
    required this.isHydrated,
  });

  @override
  List<Object?> get props => [items, isHydrated];
}

/// Synchronous 0ms cache snapshot for an announcement's comments
/// (`announcement_comments_box`).
class CommentsCacheSnapshot extends Equatable {
  final List<AnnouncementComment> items;
  final bool isHydrated;

  const CommentsCacheSnapshot({required this.items, required this.isHydrated});

  @override
  List<Object?> get props => [items, isHydrated];
}

/// Pure-Dart Domain repository contract for Course Announcements and Comments.
abstract class IAnnouncementRepository {
  /// Synchronous 0ms cache read for [courseId] (`announcements_box`).
  AnnouncementsCacheSnapshot? getCachedAnnouncementsSync(String courseId);

  /// Synchronous 0ms cache read for [announcementId] (`announcement_comments_box`).
  CommentsCacheSnapshot? getCachedCommentsSync(
    String courseId,
    String announcementId,
  );

  Stream<AnnouncementsCacheUpdate> get announcementsUpdates;

  Stream<String> get courseRemovedEvents;

  Future<Either<Failure, List<CourseAnnouncement>>> getAnnouncements(
    String courseId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, CourseAnnouncement>> getAnnouncementDetail(
    String courseId,
    String announcementId,
  );

  Future<Either<Failure, CourseAnnouncement>> createAnnouncement(
    CreateAnnouncementInput input,
  );

  Future<Either<Failure, CourseAnnouncement>> updateAnnouncement(
    UpdateAnnouncementInput input,
  );

  Future<Either<Failure, Unit>> deleteAnnouncement(
    String courseId,
    String announcementId,
  );

  Future<Either<Failure, List<AnnouncementComment>>> getComments(
    String courseId,
    String announcementId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, AnnouncementComment>> addComment(
    CreateCommentInput input,
  );

  Future<Either<Failure, AnnouncementComment>> updateComment(
    UpdateCommentInput input,
  );

  Future<Either<Failure, int>> deleteComment(
    String courseId,
    String announcementId,
    String commentId, {
    int deletedCount = 1,
  });

  Future<Either<Failure, Unit>> pinComment(
    String courseId,
    String announcementId,
    String commentId,
  );

  Future<Either<Failure, Unit>> unpinComment(
    String courseId,
    String announcementId,
    String commentId,
  );

  void resetHydration();
}
