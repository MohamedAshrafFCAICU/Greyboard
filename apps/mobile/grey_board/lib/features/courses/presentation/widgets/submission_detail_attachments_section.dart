import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/services/secure_media_preview_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../domain/entities/assignment_submission.dart';
import '../bloc/assignment_submissions_state.dart';
import '../utils/announcement_ui_helper.dart';
import 'classwork_skeleton.dart';

/// Renders submitted attachment strips and opens secure viewers or the scoped
/// media player for [SubmissionDetailSheet].
class SubmissionDetailAttachmentsSection extends StatelessWidget {
  final AssignmentSubmissionsState state;
  final InstructorSubmissionDetail? detail;
  final String submissionId;
  final ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride;
  final ValueChanged<MediaPlayerArgs>? onOpenMediaOverride;
  final void Function(BuildContext context, SubmissionAttachment attachment)
  onOpenAttachment;

  const SubmissionDetailAttachmentsSection({
    super.key,
    required this.state,
    required this.detail,
    required this.submissionId,
    required this.onOpenAttachment,
    this.onOpenAttachmentOverride,
    this.onOpenMediaOverride,
  });

  static ({AttachmentViewerArgs? attachmentArgs, MediaPlayerArgs? mediaArgs})
  buildPreviewArgs({
    required String courseId,
    required String assignmentId,
    required String submissionId,
    required SubmissionAttachment attachment,
    required bool preventRecording,
    required bool allowDeviceDownload,
  }) {
    final extHint = attachment.fileExtension.isNotEmpty
        ? attachment.fileExtension
        : attachment.fileName;
    final endpointPath = ApiConstants.assignmentSubmissionAttachmentDownload(
      courseId,
      assignmentId,
      submissionId,
      attachment.id,
    );

    if (MediaLimits.isAudioVideoExtension(extHint)) {
      return (
        attachmentArgs: null,
        mediaArgs: MediaPlayerArgs(
          courseId: courseId,
          scope: MediaPreviewScope.classwork,
          itemId: attachment.id,
          endpointPath: endpointPath,
          fileName: attachment.fileName,
          fileSizeBytes: attachment.fileSize,
          isVideo: MediaLimits.isVideoExtension(extHint),
          preventRecording: preventRecording,
          allowDeviceDownload: allowDeviceDownload,
        ),
      );
    }

    return (
      mediaArgs: null,
      attachmentArgs: AttachmentViewerArgs(
        courseId: courseId,
        attachmentId: attachment.id,
        endpointPath: endpointPath,
        fileName: attachment.fileName,
        fileSizeBytes: attachment.fileSize,
        allowDeviceDownload: allowDeviceDownload,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.classworkSubmittedFilesLabel,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        if (state.isLoadingDetail && detail == null)
          const SubmissionAttachmentsSkeleton()
        else if (state.detailError != null && detail == null)
          Text(
            state.detailError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          )
        else if (detail != null && detail!.attachments.isEmpty)
          Text(
            l10n.classworkNoAttachmentsLabel,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else if (detail != null)
          for (var i = 0; i < detail!.attachments.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.xs),
            _SubmissionFileStrip(
              attachment: detail!.attachments[i],
              onTap: () => onOpenAttachment(context, detail!.attachments[i]),
            ),
          ],
      ],
    );
  }
}

class _SubmissionFileStrip extends StatelessWidget {
  final SubmissionAttachment attachment;
  final VoidCallback onTap;

  const _SubmissionFileStrip({required this.attachment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = theme.isOled
        ? AppColors.oledCard
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.42);

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('submission_attachment_${attachment.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(
                AnnouncementUiHelper.fileIcon(
                  attachment.fileExtension.isNotEmpty
                      ? attachment.fileExtension
                      : attachment.fileName,
                ),
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '\u2066${attachment.fileName}\u2069',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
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
              Icon(
                AppIcons.preview,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
