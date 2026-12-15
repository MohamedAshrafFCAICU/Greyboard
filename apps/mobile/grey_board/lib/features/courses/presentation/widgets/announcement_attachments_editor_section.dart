import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../domain/entities/announcement_attachment.dart';
import '../../domain/entities/announcement_inputs.dart';
import '../utils/announcement_ui_helper.dart';

/// Attachment staging section inside [AnnouncementEditorSheet], rendering
/// removable existing attachments, newly staged files, restore toggle, and add CTA.
class AnnouncementAttachmentsEditorSection extends StatelessWidget {
  final List<AnnouncementAttachment> existingAttachments;
  final List<AttachmentUploadInput> newAttachments;
  final bool hasRemovedAttachments;
  final String? fieldError;
  final bool isSubmitting;
  final VoidCallback onRestoreRemoved;
  final ValueChanged<String> onRemoveExisting;
  final ValueChanged<int> onRemoveNew;
  final VoidCallback onPickFiles;

  const AnnouncementAttachmentsEditorSection({
    super.key,
    required this.existingAttachments,
    required this.newAttachments,
    required this.hasRemovedAttachments,
    required this.fieldError,
    required this.isSubmitting,
    required this.onRestoreRemoved,
    required this.onRemoveExisting,
    required this.onRemoveNew,
    required this.onPickFiles,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.announcementAttachmentsOptionalLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (hasRemovedAttachments)
              TextButton(
                key: const Key('announcement_restore_attachments_button'),
                onPressed: isSubmitting ? null : onRestoreRemoved,
                child: Text(l10n.announcementRestoreFilesAction),
              ),
          ],
        ),
        if (fieldError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            fieldError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        if (existingAttachments.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          for (final att in existingAttachments)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
              child: _StagedFileRow(
                rowKey: Key('existing_att_${att.id}'),
                removeKey: Key('remove_existing_att_${att.id}'),
                fileName: att.fileName,
                fileSize: att.fileSize,
                enabled: !isSubmitting,
                onRemove: () => onRemoveExisting(att.id),
              ),
            ),
        ],
        if (newAttachments.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          for (var i = 0; i < newAttachments.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
              child: _StagedFileRow(
                rowKey: Key('new_att_$i'),
                removeKey: Key('remove_new_att_$i'),
                fileName: newAttachments[i].fileName,
                fileSize: newAttachments[i].sizeBytes,
                isNew: true,
                enabled: !isSubmitting,
                onRemove: () => onRemoveNew(i),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.xs),
        AppActionButton(
          key: const Key('announcement_add_files_button'),
          label: l10n.announcementAddFilesAction,
          icon: AppIcons.upload,
          variant: AppButtonVariant.outline,
          onPressed:
              isSubmitting ||
                  newAttachments.length >=
                      MediaLimits.maxAnnouncementAttachmentsCount
              ? null
              : onPickFiles,
        ),
      ],
    );
  }
}

class _StagedFileRow extends StatelessWidget {
  final Key rowKey;
  final Key removeKey;
  final String fileName;
  final int fileSize;
  final bool isNew;
  final bool enabled;
  final VoidCallback onRemove;

  const _StagedFileRow({
    required this.rowKey,
    required this.removeKey,
    required this.fileName,
    required this.fileSize,
    this.isNew = false,
    required this.enabled,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      key: rowKey,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.sm + 4,
        AppSpacing.xs + 2,
        AppSpacing.xs,
        AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: isNew
            ? theme.colorScheme.primary.withValues(alpha: 0.06)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: isNew
              ? theme.colorScheme.primary.withValues(alpha: 0.30)
              : theme.dividerColor,
        ),
      ),
      child: Row(
        children: [
          Icon(
            AnnouncementUiHelper.fileIcon(fileName),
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
                  '\u2066$fileName\u2069',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  AnnouncementUiHelper.formatFileSize(fileSize),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: removeKey,
            icon: const Icon(AppIcons.clear, size: 18),
            onPressed: enabled ? onRemove : null,
          ),
        ],
      ),
    );
  }
}
