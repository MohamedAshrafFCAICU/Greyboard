import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/announcement_comment.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/announcement_comments_cubit.dart';
import '../bloc/announcement_comments_state.dart';
import '../utils/announcement_ui_helper.dart';
import 'announcement_skeleton.dart';
import 'comment_composer_bar.dart';
import 'comment_thread_node.dart';

/// Modal bottom sheet displaying threaded comments with 0ms cache seeding,
/// quiet background refresh, universal reply mentions, 2-level max visual
/// indent, and collapsed thread previews.
class AnnouncementCommentsSheet extends StatefulWidget {
  final CourseDetail course;
  final CourseAnnouncement announcement;
  final AnnouncementCommentsCubit? cubit;
  final VoidCallback? onAccessRevoked;

  const AnnouncementCommentsSheet({
    super.key,
    required this.course,
    required this.announcement,
    this.cubit,
    this.onAccessRevoked,
  });

  static Future<void> show(
    BuildContext context, {
    required CourseDetail course,
    required CourseAnnouncement announcement,
    AnnouncementCommentsCubit? cubit,
    VoidCallback? onAccessRevoked,
  }) {
    return showAppModalBottomSheet<void>(
      context: context,
      builder: (_) => AnnouncementCommentsSheet(
        course: course,
        announcement: announcement,
        cubit: cubit,
        onAccessRevoked: onAccessRevoked,
      ),
    );
  }

  @override
  State<AnnouncementCommentsSheet> createState() =>
      _AnnouncementCommentsSheetState();
}

class _AnnouncementCommentsSheetState extends State<AnnouncementCommentsSheet> {
  late final AnnouncementCommentsCubit _cubit;
  late final bool _ownsCubit;
  late final TextEditingController _composerController;
  late final TextEditingController _editController;
  final FocusNode _composerFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _composerController = TextEditingController();
    _editController = TextEditingController();
    _composerController.addListener(_refreshCounter);
    _editController.addListener(_refreshCounter);

    if (widget.cubit != null) {
      _cubit = widget.cubit!;
      _ownsCubit = false;
    } else {
      _cubit = sl<AnnouncementCommentsCubit>(
        param1: AnnouncementCommentsParams(
          courseId: widget.course.courseId,
          announcementId: widget.announcement.id,
        ),
      );
      _ownsCubit = true;
    }
    _cubit.loadComments();
  }

  void _refreshCounter() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _composerController.removeListener(_refreshCounter);
    _editController.removeListener(_refreshCounter);
    _composerController.dispose();
    _editController.dispose();
    _composerFocusNode.dispose();
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  Future<void> _submitNewComment() async {
    final ok = await _cubit.submitComment(_composerController.text);
    if (ok && mounted) {
      _composerController.clear();
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  Future<void> _confirmDeleteComment(AnnouncementComment comment) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.announcementDeleteCommentConfirmTitle,
      message: l10n.announcementDeleteCommentConfirmMessage,
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !mounted) return;
    await _cubit.deleteComment(comment);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final canAddComment = AnnouncementUiHelper.canComment(
      widget.course,
      widget.announcement,
    );

    return BlocProvider<AnnouncementCommentsCubit>.value(
      value: _cubit,
      child: BlocConsumer<AnnouncementCommentsCubit, AnnouncementCommentsState>(
        listenWhen: (prev, curr) =>
            prev.actionTimestamp != curr.actionTimestamp ||
            prev.accessRevoked != curr.accessRevoked ||
            prev.editingComment != curr.editingComment ||
            prev.replyingTo != curr.replyingTo,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop();
            widget.onAccessRevoked?.call();
            return;
          }
          if (state.editingComment != null &&
              _editController.text != state.editingComment!.content) {
            _editController.text = state.editingComment!.content;
          }
          if (state.replyingTo != null) {
            _composerFocusNode.requestFocus();
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(context, state.actionError!);
            _cubit.clearFeedback();
          }
        },
        builder: (context, state) {
          return AppBottomSheetSurface(
            maxHeightFactor: 0.9,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(AppIcons.clear, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.announcementCommentsSheetTitle,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              widget.announcement.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (!canAddComment)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm + 2,
                    ),
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.45,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          widget.course.isArchived
                              ? AppIcons.archivedFill
                              : AppIcons.commentsOff,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.course.isArchived
                                ? l10n.courseTabArchivedReadOnlyHint
                                : l10n.announcementCommentsDisabledNotice,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Flexible(child: _buildBody(context, state, canAddComment)),
                if (canAddComment) ...[
                  const Divider(height: 1),
                  CommentComposerBar(
                    controller: _composerController,
                    focusNode: _composerFocusNode,
                    replyingTo: state.replyingTo,
                    isSubmitting: state.isSubmitting,
                    onCancelReply: _cubit.cancelReply,
                    onSubmit: _submitNewComment,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AnnouncementCommentsState state,
    bool canAddComment,
  ) {
    final l10n = context.l10n;

    if (state.status == AnnouncementCommentsStatus.loading &&
        state.comments.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: CommentSkeletonList(itemCount: 3),
      );
    }

    if (state.status == AnnouncementCommentsStatus.error &&
        state.comments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: EmptyStateIndicator(
          icon: AppIcons.statusError,
          title: l10n.announcementCommentsLoadErrorTitle,
          message: state.actionError ?? l10n.unexpectedError,
          actionText: l10n.retry,
          onAction: () => _cubit.loadComments(forceRefresh: true),
        ),
      );
    }

    if (state.comments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: EmptyStateIndicator(
          icon: AppIcons.commentOutlined,
          title: l10n.announcementNoCommentsTitle,
          message: canAddComment
              ? l10n.announcementNoCommentsSubtitle
              : l10n.announcementCommentsDisabledLabel,
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: state.comments.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, index) => CommentThreadNode(
        comment: state.comments[index],
        depth: 0,
        parentAuthorName: null,
        course: widget.course,
        allowComments: canAddComment,
        state: state,
        editController: _editController,
        onReply: _cubit.startReply,
        onStartEdit: _cubit.startEdit,
        onCancelEdit: _cubit.cancelEdit,
        onSaveEdit: () => _cubit.saveEdit(_editController.text),
        onDelete: _confirmDeleteComment,
        onTogglePin: _cubit.togglePinComment,
        onToggleThread: _cubit.toggleThreadExpanded,
      ),
    );
  }
}
