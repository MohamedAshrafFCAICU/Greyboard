import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_date_picker_field.dart';
import '../../../../core/widgets/app_responsive_field_pair.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/attachment_upload_input.dart';
import '../utils/announcement_ui_helper.dart';

/// Due date + due time picker pair for [AssignmentEditorSheet].
class AssignmentDueDateTimeRow extends StatelessWidget {
  final DateTime dueLocal;
  final String? errorText;
  final bool enabled;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  const AssignmentDueDateTimeRow({
    super.key,
    required this.dueLocal,
    this.errorText,
    required this.enabled,
    required this.onPickDate,
    required this.onPickTime,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final timeFormatted = DateFormat.jm(localeTag).format(dueLocal);
    final isOled = theme.isOled;
    final isDark = theme.isDark;
    final fill = isOled
        ? AppColors.oledInputFill
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightInputFill);
    final borderColor = errorText != null && errorText!.trim().isNotEmpty
        ? theme.colorScheme.error
        : (isOled
              ? AppColors.oledBorder
              : (isDark ? theme.colorScheme.outline : AppColors.lightBorder));

    return LayoutBuilder(
      builder: (context, constraints) => AppResponsiveFieldPair(
        sideBySide: constraints.maxWidth >= 320,
        first: AppDatePickerField(
          fieldKey: const Key('assignment_due_date_field'),
          label: l10n.classworkDueDateLabel,
          hint: l10n.classworkSelectDateHint,
          selectedDate: dueLocal,
          errorText: errorText,
          enabled: enabled,
          onTap: onPickDate,
        ),
        second: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.classworkDueTimeLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Opacity(
              opacity: enabled ? 1.0 : 0.6,
              child: InkWell(
                key: const Key('assignment_due_time_field'),
                onTap: enabled ? onPickTime : null,
                borderRadius: BorderRadius.circular(14.0),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52.0),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 14.0,
                  ),
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(14.0),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.clock,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '\u2066$timeFormatted\u2069',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 15.5,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Attachment staging section inside [AssignmentEditorSheet].
class AssignmentAttachmentsEditorSection extends StatelessWidget {
  final List<AssignmentAttachment> existingAttachments;
  final List<AttachmentUploadInput> newAttachments;
  final bool hasRemovedAttachments;
  final String? fieldError;
  final bool isSubmitting;
  final VoidCallback onRestoreRemoved;
  final ValueChanged<String> onRemoveExisting;
  final ValueChanged<int> onRemoveNew;
  final VoidCallback onPickFiles;

  const AssignmentAttachmentsEditorSection({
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
                key: const Key('assignment_restore_attachments_button'),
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
        for (final att in existingAttachments) ...[
          const SizedBox(height: AppSpacing.xs),
          StagedAssignmentFileRow(
            rowKey: Key('assignment_existing_att_${att.id}'),
            removeKey: Key('assignment_remove_existing_att_${att.id}'),
            fileName: att.fileName,
            fileSize: att.fileSize,
            enabled: !isSubmitting,
            onRemove: () => onRemoveExisting(att.id),
          ),
        ],
        for (var i = 0; i < newAttachments.length; i++) ...[
          const SizedBox(height: AppSpacing.xs),
          StagedAssignmentFileRow(
            rowKey: Key('assignment_new_att_$i'),
            removeKey: Key('assignment_remove_new_att_$i'),
            fileName: newAttachments[i].fileName,
            fileSize: newAttachments[i].sizeBytes,
            isNew: true,
            enabled: !isSubmitting,
            onRemove: () => onRemoveNew(i),
          ),
        ],
        const SizedBox(height: AppSpacing.xs + 2),
        AppActionButton(
          key: const Key('assignment_add_files_button'),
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

/// Reusable monochrome staged file row shared by editor and submit sheets.
class StagedAssignmentFileRow extends StatelessWidget {
  final Key rowKey;
  final Key removeKey;
  final String fileName;
  final int fileSize;
  final bool isNew;
  final bool enabled;
  final VoidCallback onRemove;

  const StagedAssignmentFileRow({
    super.key,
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
