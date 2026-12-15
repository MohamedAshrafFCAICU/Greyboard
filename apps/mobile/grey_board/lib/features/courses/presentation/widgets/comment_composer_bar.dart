import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/announcement_comment.dart';
import '../utils/announcement_ui_helper.dart';

/// Bottom sticky composer bar for [AnnouncementCommentsSheet] with an explicit
/// `onPrimary`/`primary` send icon button safe across Light, OLED, and Signature
/// palettes.
class CommentComposerBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final AnnouncementComment? replyingTo;
  final bool isSubmitting;
  final VoidCallback onCancelReply;
  final VoidCallback onSubmit;

  const CommentComposerBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.replyingTo,
    required this.isSubmitting,
    required this.onCancelReply,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final canSend = !isSubmitting && controller.text.trim().isNotEmpty;
    final disabledFg = theme.colorScheme.onSurface.withValues(alpha: 0.38);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (replyingTo != null) ...[
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.sm + 2,
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.55,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Row(
                children: [
                  Icon(
                    AppIcons.reply,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: Text(
                      l10n.announcementReplyingToLabel(
                        replyingTo!.createdByName,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('cancel_reply_banner_button'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(AppIcons.clear, size: 16),
                    onPressed: onCancelReply,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs + 2),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AppTextField(
                  key: const Key('comment_composer_field'),
                  controller: controller,
                  focusNode: focusNode,
                  hintText: replyingTo != null
                      ? l10n.announcementWriteReplyHint
                      : l10n.announcementAddCommentHint,
                  minLines: 1,
                  maxLines: 3,
                  maxLength: AnnouncementUiHelper.maxCommentLength,
                  hideCounter: true,
                  enabled: !isSubmitting,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                key: const Key('comment_composer_send_button'),
                onPressed: canSend ? onSubmit : null,
                style:
                    IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      disabledBackgroundColor: theme.colorScheme.onSurface
                          .withValues(alpha: 0.12),
                      disabledForegroundColor: disabledFg,
                    ).copyWith(
                      iconColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.disabled)) {
                          return disabledFg;
                        }
                        return theme.colorScheme.onPrimary;
                      }),
                    ),
                icon: Icon(
                  AppIcons.send,
                  size: 18,
                  color: canSend ? theme.colorScheme.onPrimary : disabledFg,
                ),
                tooltip: l10n.announcementSendCommentTooltip,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              '\u2066${controller.text.length}/${AnnouncementUiHelper.maxCommentLength}\u2069',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
