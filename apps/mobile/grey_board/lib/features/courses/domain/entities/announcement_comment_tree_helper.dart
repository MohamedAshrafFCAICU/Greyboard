import 'announcement_comment.dart';

/// Pure-Dart recursive tree utilities shared by the comments cache delegate
/// and [AnnouncementCommentsCubit] without duplicating tree traversal logic.
class AnnouncementCommentTreeHelper {
  const AnnouncementCommentTreeHelper._();

  static List<AnnouncementComment> insertNode(
    List<AnnouncementComment> list,
    AnnouncementComment created,
  ) {
    if (created.parentCommentId == null) {
      return sortTopLevel([created, ...list]);
    }
    return List<AnnouncementComment>.unmodifiable(
      list.map((c) {
        if (c.id == created.parentCommentId) {
          final updatedReplies = List<AnnouncementComment>.unmodifiable([
            ...c.replies,
            created,
          ]);
          return c.copyWith(replies: updatedReplies);
        }
        if (c.replies.isNotEmpty) {
          return c.copyWith(replies: insertNode(c.replies, created));
        }
        return c;
      }),
    );
  }

  static List<AnnouncementComment> updateNode(
    List<AnnouncementComment> list,
    String targetId,
    AnnouncementComment Function(AnnouncementComment) transform,
  ) {
    return List<AnnouncementComment>.unmodifiable(
      list.map((c) {
        if (c.id == targetId) {
          return transform(c);
        }
        if (c.replies.isNotEmpty) {
          return c.copyWith(
            replies: updateNode(c.replies, targetId, transform),
          );
        }
        return c;
      }),
    );
  }

  static List<AnnouncementComment> removeNode(
    List<AnnouncementComment> list,
    String targetId,
  ) {
    return List<AnnouncementComment>.unmodifiable(
      list.where((c) => c.id != targetId).map((c) {
        if (c.replies.isNotEmpty) {
          return c.copyWith(replies: removeNode(c.replies, targetId));
        }
        return c;
      }),
    );
  }

  static List<AnnouncementComment> sortTopLevel(
    List<AnnouncementComment> list,
  ) {
    final sorted = List<AnnouncementComment>.of(list);
    sorted.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.createdOn.compareTo(a.createdOn);
    });
    return List<AnnouncementComment>.unmodifiable(sorted);
  }

  /// Resolves the top-level root comment ID owning [targetCommentId], or `null`
  /// if not found in [topLevelComments].
  static String? findRootThreadId(
    List<AnnouncementComment> topLevelComments,
    String targetCommentId,
  ) {
    for (final root in topLevelComments) {
      if (root.id == targetCommentId ||
          _containsComment(root.replies, targetCommentId)) {
        return root.id;
      }
    }
    return null;
  }

  static bool _containsComment(
    List<AnnouncementComment> replies,
    String targetId,
  ) {
    for (final reply in replies) {
      if (reply.id == targetId || _containsComment(reply.replies, targetId)) {
        return true;
      }
    }
    return false;
  }
}
