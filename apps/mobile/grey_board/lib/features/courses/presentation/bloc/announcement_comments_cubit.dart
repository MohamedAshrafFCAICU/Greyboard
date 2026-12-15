import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/i_session_controller.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/announcement_comment.dart';
import '../../domain/entities/announcement_comment_tree_helper.dart';
import '../../domain/entities/announcement_inputs.dart';
import '../../domain/repositories/i_announcement_repository.dart';
import '../../domain/usecases/add_announcement_comment_usecase.dart';
import '../../domain/usecases/delete_announcement_comment_usecase.dart';
import '../../domain/usecases/get_announcement_comments_usecase.dart';
import '../../domain/usecases/toggle_pin_announcement_comment_usecase.dart';
import '../../domain/usecases/update_announcement_comment_usecase.dart';
import 'announcement_comments_state.dart';

class AnnouncementCommentsParams {
  final String courseId;
  final String announcementId;

  const AnnouncementCommentsParams({
    required this.courseId,
    required this.announcementId,
  });
}

class AnnouncementCommentsCubit extends Cubit<AnnouncementCommentsState> {
  final String courseId;
  final String announcementId;
  final IAnnouncementRepository? repository;
  final GetAnnouncementCommentsUseCase getCommentsUseCase;
  final AddAnnouncementCommentUseCase addCommentUseCase;
  final UpdateAnnouncementCommentUseCase updateCommentUseCase;
  final DeleteAnnouncementCommentUseCase deleteCommentUseCase;
  final TogglePinAnnouncementCommentUseCase togglePinCommentUseCase;

  AnnouncementCommentsCubit({
    required this.courseId,
    required this.announcementId,
    this.repository,
    required this.getCommentsUseCase,
    required this.addCommentUseCase,
    required this.updateCommentUseCase,
    required this.deleteCommentUseCase,
    required this.togglePinCommentUseCase,
    ISessionController? sessionController,
    String? currentUserIdOverride,
  }) : super(
         _seedInitialState(
           repository: repository,
           courseId: courseId,
           announcementId: announcementId,
           currentUserId:
               currentUserIdOverride ?? sessionController?.current.userId ?? '',
         ),
       );

  static AnnouncementCommentsState _seedInitialState({
    required IAnnouncementRepository? repository,
    required String courseId,
    required String announcementId,
    required String currentUserId,
  }) {
    final snapshot = repository?.getCachedCommentsSync(
      courseId,
      announcementId,
    );
    if (snapshot != null &&
        (snapshot.items.isNotEmpty || snapshot.isHydrated)) {
      return AnnouncementCommentsState(
        status: AnnouncementCommentsStatus.loaded,
        comments: snapshot.items,
        currentUserId: currentUserId,
      );
    }
    return AnnouncementCommentsState(currentUserId: currentUserId);
  }

  Future<void> loadComments({bool forceRefresh = false}) async {
    final hasVisible =
        state.comments.isNotEmpty ||
        state.status == AnnouncementCommentsStatus.loaded;

    if (hasVisible) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(state.copyWith(status: AnnouncementCommentsStatus.loading));
    }

    final result = await getCommentsUseCase(
      courseId,
      announcementId,
      forceRefresh: forceRefresh || hasVisible,
    );
    if (isClosed) return;

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              isRefreshing: false,
              status: AnnouncementCommentsStatus.error,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            isRefreshing: false,
            status: state.comments.isEmpty && !hasVisible
                ? AnnouncementCommentsStatus.error
                : AnnouncementCommentsStatus.loaded,
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (comments) {
        emit(
          state.copyWith(
            status: AnnouncementCommentsStatus.loaded,
            isRefreshing: false,
            comments: comments,
          ),
        );
      },
    );
  }

  void startReply(AnnouncementComment target) {
    emit(
      state.copyWith(
        replyingTo: FieldUpdate<AnnouncementComment?>(target),
        editingComment: const FieldUpdate<AnnouncementComment?>(null),
      ),
    );
  }

  void cancelReply() {
    emit(
      state.copyWith(replyingTo: const FieldUpdate<AnnouncementComment?>(null)),
    );
  }

  void startEdit(AnnouncementComment target) {
    emit(
      state.copyWith(
        editingComment: FieldUpdate<AnnouncementComment?>(target),
        replyingTo: const FieldUpdate<AnnouncementComment?>(null),
      ),
    );
  }

  void cancelEdit() {
    emit(
      state.copyWith(
        editingComment: const FieldUpdate<AnnouncementComment?>(null),
      ),
    );
  }

  void toggleThreadExpanded(String rootCommentId) {
    final next = Set<String>.of(state.expandedThreadIds);
    if (next.contains(rootCommentId)) {
      next.remove(rootCommentId);
    } else {
      next.add(rootCommentId);
    }
    emit(state.copyWith(expandedThreadIds: next));
  }

  Future<bool> submitComment(String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty || state.isSubmitting) return false;

    final parentId = state.replyingTo?.id;
    emit(
      state.copyWith(
        isSubmitting: true,
        actionError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await addCommentUseCase(
      CreateCommentInput(
        courseId: courseId,
        announcementId: announcementId,
        content: trimmed,
        parentCommentId: parentId,
      ),
    );
    if (isClosed) return false;

    return result.fold(
      (failure) {
        _emitActionFailure(failure, stopSubmitting: true);
        return false;
      },
      (created) {
        final nextComments = AnnouncementCommentTreeHelper.insertNode(
          state.comments,
          created,
        );
        final nextExpanded = Set<String>.of(state.expandedThreadIds);
        if (parentId != null) {
          final rootId =
              AnnouncementCommentTreeHelper.findRootThreadId(
                nextComments,
                parentId,
              ) ??
              parentId;
          nextExpanded.add(rootId);
        }
        emit(
          state.copyWith(
            status: AnnouncementCommentsStatus.loaded,
            isSubmitting: false,
            comments: nextComments,
            expandedThreadIds: nextExpanded,
            replyingTo: const FieldUpdate<AnnouncementComment?>(null),
          ),
        );
        return true;
      },
    );
  }

  Future<bool> saveEdit(String content) async {
    final target = state.editingComment;
    final trimmed = content.trim();
    if (target == null || trimmed.isEmpty || state.isSubmitting) return false;
    if (trimmed == target.content.trim()) {
      cancelEdit();
      return true;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        actionError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await updateCommentUseCase(
      UpdateCommentInput(
        courseId: courseId,
        announcementId: announcementId,
        commentId: target.id,
        content: trimmed,
      ),
    );
    if (isClosed) return false;

    return result.fold(
      (failure) {
        _emitActionFailure(failure, stopSubmitting: true);
        return false;
      },
      (updated) {
        final nextComments = AnnouncementCommentTreeHelper.updateNode(
          state.comments,
          updated.id,
          (existing) =>
              existing.copyWith(content: updated.content, isEdited: true),
        );
        emit(
          state.copyWith(
            isSubmitting: false,
            comments: nextComments,
            editingComment: const FieldUpdate<AnnouncementComment?>(null),
          ),
        );
        return true;
      },
    );
  }

  Future<void> deleteComment(AnnouncementComment target) async {
    if (state.busyCommentIds.contains(target.id)) return;

    final nextBusy = Set<String>.of(state.busyCommentIds)..add(target.id);
    emit(state.copyWith(busyCommentIds: nextBusy));

    final deletedCount = target.totalNodeCount;
    final result = await deleteCommentUseCase(
      courseId,
      announcementId,
      target.id,
      deletedCount: deletedCount,
    );
    if (isClosed) return;

    final afterBusy = Set<String>.of(state.busyCommentIds)..remove(target.id);
    result.fold(
      (failure) => _emitActionFailure(failure, busyCommentIds: afterBusy),
      (_) {
        final nextComments = AnnouncementCommentTreeHelper.removeNode(
          state.comments,
          target.id,
        );
        emit(
          state.copyWith(
            busyCommentIds: afterBusy,
            comments: nextComments,
            replyingTo: state.replyingTo?.id == target.id
                ? const FieldUpdate<AnnouncementComment?>(null)
                : null,
            editingComment: state.editingComment?.id == target.id
                ? const FieldUpdate<AnnouncementComment?>(null)
                : null,
          ),
        );
      },
    );
  }

  Future<void> togglePinComment(AnnouncementComment target) async {
    if (state.busyCommentIds.contains(target.id)) return;

    final nextBusy = Set<String>.of(state.busyCommentIds)..add(target.id);
    emit(state.copyWith(busyCommentIds: nextBusy));

    final nextPinned = !target.isPinned;
    final result = await togglePinCommentUseCase(
      courseId: courseId,
      announcementId: announcementId,
      commentId: target.id,
      pin: nextPinned,
    );
    if (isClosed) return;

    final afterBusy = Set<String>.of(state.busyCommentIds)..remove(target.id);
    result.fold(
      (failure) => _emitActionFailure(failure, busyCommentIds: afterBusy),
      (_) {
        final updated = AnnouncementCommentTreeHelper.updateNode(
          state.comments,
          target.id,
          (existing) => existing.copyWith(isPinned: nextPinned),
        );
        emit(
          state.copyWith(
            busyCommentIds: afterBusy,
            comments: AnnouncementCommentTreeHelper.sortTopLevel(updated),
          ),
        );
      },
    );
  }

  void _emitActionFailure(
    Failure failure, {
    bool stopSubmitting = false,
    Set<String>? busyCommentIds,
  }) {
    emit(
      state.copyWith(
        isSubmitting: stopSubmitting ? false : null,
        busyCommentIds: busyCommentIds,
        accessRevoked: failure is CourseAccessRevokedFailure ? true : null,
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void clearFeedback() {
    emit(
      state.copyWith(
        actionError: const FieldUpdate<String?>(null),
        actionTimestamp: const FieldUpdate<DateTime?>(null),
      ),
    );
  }
}
