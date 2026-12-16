import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/course_attachment_picker.dart';
import '../../domain/entities/attachment_upload_input.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_assignment_inputs.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/classwork_event.dart';
import '../bloc/classwork_state.dart';
import '../utils/classwork_ui_helper.dart';
import 'announcement_editor_sheet.dart';
import 'assignment_editor_parts.dart';

/// Modal bottom sheet allowing students to attach files (`>= 1`) and submit
/// an assignment (`POST /api/course/{courseId}/assignments/{id}/submissions`).
class AssignmentSubmitSheet extends StatefulWidget {
  final String courseId;
  final CourseAssignment assignment;
  final ClassworkBloc bloc;
  final AnnouncementAttachmentPickerCallback? pickAttachments;

  const AssignmentSubmitSheet({
    super.key,
    required this.courseId,
    required this.assignment,
    required this.bloc,
    this.pickAttachments,
  });

  static Future<void> showAndSubmit(
    BuildContext context, {
    required String courseId,
    required CourseAssignment assignment,
    required ClassworkBloc bloc,
    AnnouncementAttachmentPickerCallback? pickAttachments,
  }) async {
    final l10n = context.l10n;
    final submitted = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.classworkSubmitSheetTitle,
      child: AssignmentSubmitSheet(
        courseId: courseId,
        assignment: assignment,
        bloc: bloc,
        pickAttachments: pickAttachments,
      ),
    );
    if (submitted == true && context.mounted) {
      SnackBarUtils.showSuccess(context, l10n.classworkSubmittedToast);
      bloc.add(const ClassworkFeedbackCleared());
    }
  }

  @override
  State<AssignmentSubmitSheet> createState() => _AssignmentSubmitSheetState();
}

class _AssignmentSubmitSheetState extends State<AssignmentSubmitSheet> {
  final List<AttachmentUploadInput> _files = <AttachmentUploadInput>[];
  final Set<String> _stagedPaths = <String>{};
  String? _inlineError;

  @override
  void dispose() {
    unawaited(CourseAttachmentPicker.cleanupStagedFiles(_stagedPaths));
    super.dispose();
  }

  Future<void> _handlePickFiles() async {
    final remaining =
        MediaLimits.maxAnnouncementAttachmentsCount - _files.length;
    final picked = widget.pickAttachments != null
        ? await widget.pickAttachments!(context, remaining)
        : await CourseAttachmentPicker.show(context, remainingSlots: remaining);
    if (!mounted || picked.isEmpty) return;

    setState(() {
      _inlineError = null;
      for (final file in picked) {
        if (_files.length >= MediaLimits.maxAnnouncementAttachmentsCount) {
          if (file.filePath.isNotEmpty) {
            unawaited(
              CourseAttachmentPicker.cleanupStagedFiles([file.filePath]),
            );
          }
          break;
        }
        if (file.filePath.isNotEmpty) _stagedPaths.add(file.filePath);
        _files.add(
          AttachmentUploadInput(
            filePath: file.filePath,
            fileName: file.fileName,
            sizeBytes: file.sizeBytes,
            mimeType: file.mimeType,
            bytes: file.bytes,
          ),
        );
      }
    });
  }

  void _removeFile(int index) {
    final removed = _files[index];
    setState(() => _files.removeAt(index));
    if (removed.filePath.isNotEmpty) {
      _stagedPaths.remove(removed.filePath);
      unawaited(CourseAttachmentPicker.cleanupStagedFiles([removed.filePath]));
    }
  }

  void _submit() {
    if (_files.isEmpty) {
      setState(
        () => _inlineError = context.l10n.classworkSubmitFilesRequiredError,
      );
      return;
    }
    setState(() => _inlineError = null);
    widget.bloc.add(
      ClassworkSubmitAssignmentRequested(
        SubmitAssignmentInput(
          courseId: widget.courseId,
          assignmentId: widget.assignment.id,
          files: List<AttachmentUploadInput>.unmodifiable(_files),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final isPastDue = widget.assignment.isPastDueAt(DateTime.now().toUtc());

    return BlocProvider<ClassworkBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<ClassworkBloc, ClassworkState>(
        listenWhen: (prev, curr) =>
            prev.submissionSuccess != curr.submissionSuccess ||
            prev.accessRevoked != curr.accessRevoked ||
            prev.actionTimestamp != curr.actionTimestamp,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop(false);
            return;
          }
          if (state.submissionSuccess) {
            Navigator.of(context).pop(true);
            return;
          }
          if (state.editorMediaErrorCode != null) {
            SnackBarUtils.showError(
              context,
              l10n.attachmentInputErrorMessage(state.editorMediaErrorCode!),
            );
            widget.bloc.add(const ClassworkFeedbackCleared());
            return;
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            setState(
              () => _inlineError = ClassworkUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            widget.bloc.add(const ClassworkFeedbackCleared());
          }
        },
        builder: (context, state) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.assignment.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.classworkDueLabel(
                          ClassworkUiHelper.formatDueDateTime(
                            widget.assignment.dueDate,
                            localeTag,
                          ),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (isPastDue) ...[
                        const SizedBox(height: AppSpacing.sm),
                        AppContentCard(
                          padding: const EdgeInsets.all(AppSpacing.sm + 4),
                          child: Row(
                            children: [
                              AppStatusBadge(
                                label: l10n.classworkLateBadge,
                                icon: AppIcons.clock,
                                variant: AppStatusBadgeVariant.warning,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  l10n.classworkLateSubmitWarning,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.classworkSubmitFilesLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_inlineError != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _inlineError!,
                          key: const Key('assignment_submit_error_text'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ],
                      for (var i = 0; i < _files.length; i++) ...[
                        const SizedBox(height: AppSpacing.xs + 2),
                        StagedAssignmentFileRow(
                          rowKey: Key('submission_file_$i'),
                          removeKey: Key('remove_submission_file_$i'),
                          fileName: _files[i].fileName,
                          fileSize: _files[i].sizeBytes,
                          isNew: true,
                          enabled: !state.isSubmitting,
                          onRemove: () => _removeFile(i),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      AppActionButton(
                        key: const Key('submission_add_files_button'),
                        label: l10n.announcementAddFilesAction,
                        icon: AppIcons.upload,
                        variant: AppButtonVariant.outline,
                        onPressed:
                            state.isSubmitting ||
                                _files.length >=
                                    MediaLimits.maxAnnouncementAttachmentsCount
                            ? null
                            : _handlePickFiles,
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    AppActionButton(
                      key: const Key('submission_cancel_button'),
                      label: l10n.cancel,
                      variant: AppButtonVariant.outline,
                      isFullWidth: false,
                      onPressed: state.isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppActionButton(
                        key: const Key('submission_confirm_button'),
                        label: l10n.classworkSubmitConfirmAction,
                        loadingLabel: l10n.classworkSubmittingAction,
                        isLoading: state.isSubmitting,
                        onPressed: state.isSubmitting ? null : _submit,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
