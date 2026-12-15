import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../domain/entities/announcement_attachment.dart';
import '../../domain/entities/course_announcement.dart';
import '../utils/announcement_ui_helper.dart';

/// Attachments section rendered inside an expanded [AnnouncementCard].
class AnnouncementAttachmentsSection extends StatelessWidget {
  final CourseAnnouncement announcement;
  final bool isLoadingDetail;
  final ValueChanged<AnnouncementAttachment> onOpenAttachment;

  const AnnouncementAttachmentsSection({
    super.key,
    required this.announcement,
    required this.isLoadingDetail,
    required this.onOpenAttachment,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final attachments = announcement.attachments;

    if (isLoadingDetail || attachments == null) {
      return const SkeletonLoader(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SkeletonBone(height: 44),
            SizedBox(height: AppSpacing.xs),
          ],
        ),
      );
    }

    if (attachments.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.announcementAttachmentsHeader(
            '\u2066${attachments.length}\u2069',
          ),
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        for (var i = 0; i < attachments.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.xs + 2),
          _AttachmentTile(
            attachment: attachments[i],
            onTap: () => onOpenAttachment(attachments[i]),
          ),
        ],
      ],
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  final AnnouncementAttachment attachment;
  final VoidCallback onTap;

  const _AttachmentTile({required this.attachment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(color: theme.dividerColor, width: 1.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('announcement_attachment_${attachment.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 2,
          ),
          child: Row(
            children: [
              Icon(
                AnnouncementUiHelper.fileIcon(
                  attachment.fileExtension.isNotEmpty
                      ? attachment.fileExtension
                      : attachment.fileName,
                ),
                size: 19,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '\u2066${attachment.fileName}\u2069',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      AnnouncementUiHelper.formatFileSize(attachment.fileSize),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Tooltip(
                message: l10n.announcementPreviewAttachmentTooltip,
                child: Icon(
                  AppIcons.preview,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Comments footer trigger bar inside an expanded [AnnouncementCard].
class AnnouncementCommentsFooterBar extends StatelessWidget {
  final CourseAnnouncement announcement;
  final bool isArchived;
  final VoidCallback onOpenComments;

  const AnnouncementCommentsFooterBar({
    super.key,
    required this.announcement,
    required this.isArchived,
    required this.onOpenComments,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    if (!announcement.allowComments && announcement.commentCount == 0) {
      return Row(
        children: [
          Icon(
            AppIcons.commentsOff,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Text(
            l10n.announcementCommentsDisabledLabel,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    final label = announcement.commentCount > 0
        ? l10n.announcementCommentsCount(announcement.commentCount)
        : (isArchived
              ? l10n.announcementViewCommentsAction
              : l10n.announcementAddCommentHint);

    return InkWell(
      key: Key('announcement_comments_trigger_${announcement.id}'),
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      onTap: onOpenComments,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: theme.dividerColor, width: 1.0),
        ),
        child: Row(
          children: [
            Icon(
              AppIcons.commentOutlined,
              size: 17,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              AppIcons.chevronForward,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
