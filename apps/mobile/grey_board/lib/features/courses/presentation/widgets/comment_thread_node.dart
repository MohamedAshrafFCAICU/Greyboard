import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/announcement_comment.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/announcement_comments_state.dart';
import '../utils/announcement_ui_helper.dart';

enum _CommentMenuAction { pin, edit, delete }

/// Threaded comment node enforcing:
/// - Universal `"Replying to <parentAuthorName>"` badge on every reply (`depth >= 1`)
/// - Max 2 visual indent levels / 3 visual tiers (`depth == 0, 1, 2`, clamped at `2` for `depth >= 3`)
/// - Default collapsed preview on top-level (`depth == 0`) comments: self + first reply only +
///   `"Show N more replies"` / `"Hide replies"` toggle.
class CommentThreadNode extends StatelessWidget {
  final AnnouncementComment comment;
  final int depth;
  final String? parentAuthorName;
  final bool suppressChildren;
  final CourseDetail course;
  final bool allowComments;
  final AnnouncementCommentsState state;
  final TextEditingController editController;
  final ValueChanged<AnnouncementComment> onReply;
  final ValueChanged<AnnouncementComment> onStartEdit;
  final VoidCallback onCancelEdit;
  final VoidCallback onSaveEdit;
  final ValueChanged<AnnouncementComment> onDelete;
  final ValueChanged<AnnouncementComment> onTogglePin;
  final ValueChanged<String> onToggleThread;

  const CommentThreadNode({
    super.key,
    required this.comment,
    required this.depth,
    required this.parentAuthorName,
    this.suppressChildren = false,
    required this.course,
    required this.allowComments,
    required this.state,
    required this.editController,
    required this.onReply,
    required this.onStartEdit,
    required this.onCancelEdit,
    required this.onSaveEdit,
    required this.onDelete,
    required this.onTogglePin,
    required this.onToggleThread,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;

    final isEditing = state.editingComment?.id == comment.id;
    final isBusy = state.busyCommentIds.contains(comment.id);
    final isTopLevel = depth == 0;
    final isThreadExpanded = state.expandedThreadIds.contains(comment.id);
    final totalRepliesInThread = isTopLevel ? comment.totalNodeCount - 1 : 0;
    final hiddenRemaining = isTopLevel
        ? (totalRepliesInThread - 1).clamp(0, 1 << 30)
        : 0;

    final canEdit = AnnouncementUiHelper.canEditComment(
      course,
      comment,
      state.currentUserId,
    );
    final canDelete = AnnouncementUiHelper.canDeleteComment(
      course,
      comment,
      state.currentUserId,
    );
    final canPin = AnnouncementUiHelper.canPinComment(course);
    final hasMenu = canEdit || canDelete || canPin;

    final initialChar = comment.createdByName.trim().isNotEmpty
        ? comment.createdByName.trim()[0].toUpperCase()
        : '?';

    final visibleReplies = suppressChildren || comment.replies.isEmpty
        ? const <AnnouncementComment>[]
        : (isTopLevel && !isThreadExpanded
              ? <AnnouncementComment>[comment.replies.first]
              : comment.replies);
    final indentChildren = depth < 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedOpacity(
          opacity: isBusy ? 0.55 : 1.0,
          duration: const Duration(milliseconds: 160),
          child: IgnorePointer(
            ignoring: isBusy,
            child: AppContentCard(
              key: Key('comment_card_${comment.id}'),
              padding: const EdgeInsets.all(AppSpacing.sm + 4),
              borderColor: comment.isPinned
                  ? theme.colorScheme.primary.withValues(alpha: 0.45)
                  : null,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: theme.colorScheme.primary.withValues(
                      alpha: 0.12,
                    ),
                    child: Text(
                      initialChar,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: AppSpacing.xs + 2,
                                runSpacing: 2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    comment.createdByName,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (comment.isPinned)
                                    AppStatusBadge(
                                      label: l10n.announcementPinnedBadge,
                                      icon: AppIcons.pin,
                                      variant: AppStatusBadgeVariant.info,
                                    ),
                                  Text(
                                    DateFormatter.formatSmart(
                                      comment.createdOn,
                                      localeCode,
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  if (comment.isEdited)
                                    Text(
                                      l10n.announcementEditedTag,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontStyle: FontStyle.italic,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            if (hasMenu)
                              AppPopupMenu<_CommentMenuAction>(
                                key: Key('comment_menu_${comment.id}'),
                                tooltip: l10n.announcementCommentActionsTooltip,
                                showTriggerBackground: false,
                                items: [
                                  if (canPin)
                                    AppPopupMenuItem<_CommentMenuAction>(
                                      itemKey: Key('comment_pin_${comment.id}'),
                                      value: _CommentMenuAction.pin,
                                      label: comment.isPinned
                                          ? l10n.announcementUnpinAction
                                          : l10n.announcementPinAction,
                                      icon: comment.isPinned
                                          ? AppIcons.pinOutlined
                                          : AppIcons.pin,
                                    ),
                                  if (canEdit)
                                    AppPopupMenuItem<_CommentMenuAction>(
                                      itemKey: Key(
                                        'comment_edit_${comment.id}',
                                      ),
                                      value: _CommentMenuAction.edit,
                                      label: l10n.announcementEditAction,
                                      icon: AppIcons.edit,
                                    ),
                                  if (canDelete)
                                    AppPopupMenuItem<_CommentMenuAction>(
                                      itemKey: Key(
                                        'comment_delete_${comment.id}',
                                      ),
                                      value: _CommentMenuAction.delete,
                                      label: l10n.delete,
                                      icon: AppIcons.trash,
                                      isDestructive: true,
                                    ),
                                ],
                                onSelected: (action) {
                                  switch (action) {
                                    case _CommentMenuAction.pin:
                                      onTogglePin(comment);
                                    case _CommentMenuAction.edit:
                                      onStartEdit(comment);
                                    case _CommentMenuAction.delete:
                                      onDelete(comment);
                                  }
                                },
                              ),
                          ],
                        ),
                        if (depth >= 1 && parentAuthorName != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Container(
                            key: Key('replying_to_badge_${comment.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusSm,
                              ),
                            ),
                            child: Text(
                              l10n.announcementReplyingToLabel(
                                parentAuthorName!,
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xs),
                        if (isEditing) ...[
                          AppTextField(
                            key: Key('edit_comment_field_${comment.id}'),
                            controller: editController,
                            maxLines: 3,
                            minLines: 1,
                            maxLength: AnnouncementUiHelper.maxCommentLength,
                            hideCounter: true,
                            enabled: !state.isSubmitting,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              Text(
                                '\u2066${editController.text.length}/${AnnouncementUiHelper.maxCommentLength}\u2069',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                key: Key('cancel_edit_comment_${comment.id}'),
                                onPressed: state.isSubmitting
                                    ? null
                                    : onCancelEdit,
                                child: Text(l10n.cancel),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              AppActionButton(
                                key: Key('save_edit_comment_${comment.id}'),
                                label: l10n.save,
                                isFullWidth: false,
                                isLoading: state.isSubmitting,
                                onPressed:
                                    state.isSubmitting ||
                                        editController.text.trim().isEmpty
                                    ? null
                                    : onSaveEdit,
                              ),
                            ],
                          ),
                        ] else ...[
                          Text(
                            comment.content,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs + 2),
                          Wrap(
                            spacing: AppSpacing.md,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (allowComments)
                                InkWell(
                                  key: Key('reply_comment_${comment.id}'),
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusSm,
                                  ),
                                  onTap: () => onReply(comment),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          AppIcons.reply,
                                          size: 14,
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          l10n.announcementReplyAction,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topCenter,
          child: ClipRect(
            child: visibleReplies.isNotEmpty
                ? Padding(
                    key: Key('comment_replies_container_${comment.id}'),
                    padding: EdgeInsetsDirectional.only(
                      start: indentChildren ? 6.0 : 0.0,
                      top: AppSpacing.sm,
                    ),
                    child: Container(
                      decoration: indentChildren
                          ? BoxDecoration(
                              border: BorderDirectional(
                                start: BorderSide(
                                  color: theme.dividerColor,
                                  width: 1.5,
                                ),
                              ),
                            )
                          : null,
                      padding: EdgeInsetsDirectional.only(
                        start: indentChildren ? 8.0 : 0.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < visibleReplies.length; i++) ...[
                            if (i > 0) const SizedBox(height: AppSpacing.sm),
                            CommentThreadNode(
                              comment: visibleReplies[i],
                              depth: depth + 1,
                              parentAuthorName: comment.createdByName,
                              suppressChildren: isTopLevel && !isThreadExpanded,
                              course: course,
                              allowComments: allowComments,
                              state: state,
                              editController: editController,
                              onReply: onReply,
                              onStartEdit: onStartEdit,
                              onCancelEdit: onCancelEdit,
                              onSaveEdit: onSaveEdit,
                              onDelete: onDelete,
                              onTogglePin: onTogglePin,
                              onToggleThread: onToggleThread,
                            ),
                          ],
                          if (isTopLevel && hiddenRemaining > 0) ...[
                            const SizedBox(height: AppSpacing.xs + 2),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: InkWell(
                                key: Key('toggle_replies_${comment.id}'),
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusSm,
                                ),
                                onTap: () => onToggleThread(comment.id),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    isThreadExpanded
                                        ? l10n.announcementHideRepliesAction
                                        : l10n.announcementShowMoreRepliesAction(
                                            hiddenRemaining,
                                          ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
