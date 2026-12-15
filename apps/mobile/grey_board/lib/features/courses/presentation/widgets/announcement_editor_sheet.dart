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
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/course_attachment_picker.dart';
import '../../domain/entities/announcement_attachment.dart';
import '../../domain/entities/announcement_inputs.dart';
import '../../domain/entities/course_announcement.dart';
import '../bloc/announcements_bloc.dart';
import '../bloc/announcements_event.dart';
import '../bloc/announcements_state.dart';
import '../utils/announcement_ui_helper.dart';
import 'announcement_attachments_editor_section.dart';

typedef AnnouncementAttachmentPickerCallback =
    Future<List<PickedAttachmentData>> Function(
      BuildContext context,
      int remainingSlots,
    );

/// Modal editor sheet for creating or editing a course announcement with
/// multi-file attachments, live character counters, and a `_hasChanges` guard.
class AnnouncementEditorSheet extends StatefulWidget {
  final String courseId;
  final AnnouncementsBloc bloc;
  final CourseAnnouncement? initialAnnouncement;
  final AnnouncementAttachmentPickerCallback? pickAttachments;

  const AnnouncementEditorSheet({
    super.key,
    required this.courseId,
    required this.bloc,
    this.initialAnnouncement,
    this.pickAttachments,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String courseId,
    required AnnouncementsBloc bloc,
    CourseAnnouncement? initialAnnouncement,
    AnnouncementAttachmentPickerCallback? pickAttachments,
  }) {
    final l10n = context.l10n;
    final title = initialAnnouncement == null
        ? l10n.announcementNewTitle
        : l10n.announcementEditTitle;

    return AppEditorSheet.show<bool>(
      context: context,
      title: title,
      child: AnnouncementEditorSheet(
        courseId: courseId,
        bloc: bloc,
        initialAnnouncement: initialAnnouncement,
        pickAttachments: pickAttachments,
      ),
    );
  }

  @override
  State<AnnouncementEditorSheet> createState() =>
      _AnnouncementEditorSheetState();
}

class _AnnouncementEditorSheetState extends State<AnnouncementEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  late bool _isPinned;
  late bool _allowComments;
  late List<AnnouncementAttachment> _existingAttachments;
  final List<String> _removedAttachmentIds = <String>[];
  final List<AttachmentUploadInput> _newAttachments = <AttachmentUploadInput>[];
  final Set<String> _stagedPaths = <String>{};

  bool get _isEditMode => widget.initialAnnouncement != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAnnouncement;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _contentController = TextEditingController(text: initial?.content ?? '');
    _isPinned = initial?.isPinned ?? false;
    _allowComments = initial?.allowComments ?? true;
    _existingAttachments = List<AnnouncementAttachment>.of(
      initial?.attachments ?? const <AnnouncementAttachment>[],
    );

    _titleController.addListener(_onTextChanged);
    _contentController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    unawaited(CourseAttachmentPicker.cleanupStagedFiles(_stagedPaths));
    _titleController.removeListener(_onTextChanged);
    _contentController.removeListener(_onTextChanged);
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    final initial = widget.initialAnnouncement;
    if (initial == null) {
      return _titleController.text.trim().isNotEmpty ||
          _contentController.text.trim().isNotEmpty ||
          _newAttachments.isNotEmpty ||
          _isPinned ||
          !_allowComments;
    }
    if (_titleController.text.trim() != initial.title.trim()) return true;
    if (_contentController.text.trim() != initial.content.trim()) return true;
    if (_isPinned != initial.isPinned) return true;
    if (_allowComments != initial.allowComments) return true;
    if (_removedAttachmentIds.isNotEmpty) return true;
    if (_newAttachments.isNotEmpty) return true;
    return false;
  }

  Future<void> _handlePickFiles() async {
    final remaining =
        MediaLimits.maxAnnouncementAttachmentsCount - _newAttachments.length;
    final picked = widget.pickAttachments != null
        ? await widget.pickAttachments!(context, remaining)
        : await CourseAttachmentPicker.show(context, remainingSlots: remaining);

    if (!mounted || picked.isEmpty) return;

    setState(() {
      for (final file in picked) {
        if (_newAttachments.length >=
            MediaLimits.maxAnnouncementAttachmentsCount) {
          if (file.filePath.isNotEmpty) {
            unawaited(
              CourseAttachmentPicker.cleanupStagedFiles([file.filePath]),
            );
          }
          break;
        }
        final alreadyStaged = _newAttachments.any(
          (a) =>
              a.fileName == file.fileName &&
              a.filePath == file.filePath &&
              a.sizeBytes == file.sizeBytes,
        );
        if (alreadyStaged) {
          if (file.filePath.isNotEmpty) {
            unawaited(
              CourseAttachmentPicker.cleanupStagedFiles([file.filePath]),
            );
          }
          continue;
        }
        if (file.filePath.isNotEmpty) {
          _stagedPaths.add(file.filePath);
        }
        _newAttachments.add(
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

  void _removeExistingAttachment(String attachmentId) {
    setState(() {
      _existingAttachments.removeWhere((a) => a.id == attachmentId);
      if (!_removedAttachmentIds.contains(attachmentId)) {
        _removedAttachmentIds.add(attachmentId);
      }
    });
  }

  void _restoreRemovedAttachments() {
    final initial = widget.initialAnnouncement?.attachments;
    if (initial == null) return;
    setState(() {
      _existingAttachments = List<AnnouncementAttachment>.of(initial);
      _removedAttachmentIds.clear();
    });
  }

  void _removeNewAttachment(int index) {
    final removed = _newAttachments[index];
    setState(() {
      _newAttachments.removeAt(index);
    });
    if (removed.filePath.isNotEmpty) {
      _stagedPaths.remove(removed.filePath);
      unawaited(CourseAttachmentPicker.cleanupStagedFiles([removed.filePath]));
    }
  }

  void _submit() {
    if (_isEditMode && !_hasChanges) {
      Navigator.of(context).pop(false);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();

    if (_isEditMode) {
      widget.bloc.add(
        AnnouncementUpdateRequested(
          UpdateAnnouncementInput(
            courseId: widget.courseId,
            announcementId: widget.initialAnnouncement!.id,
            title: _titleController.text.trim(),
            content: _contentController.text.trim(),
            isPinned: _isPinned,
            allowComments: _allowComments,
            removeAttachmentIds: List<String>.unmodifiable(
              _removedAttachmentIds,
            ),
            newAttachments: List<AttachmentUploadInput>.unmodifiable(
              _newAttachments,
            ),
          ),
        ),
      );
    } else {
      widget.bloc.add(
        AnnouncementCreateRequested(
          CreateAnnouncementInput(
            courseId: widget.courseId,
            title: _titleController.text.trim(),
            content: _contentController.text.trim(),
            isPinned: _isPinned,
            allowComments: _allowComments,
            attachments: List<AttachmentUploadInput>.unmodifiable(
              _newAttachments,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocProvider<AnnouncementsBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<AnnouncementsBloc, AnnouncementsState>(
        listenWhen: (prev, curr) =>
            prev.editorSuccess != curr.editorSuccess ||
            prev.accessRevoked != curr.accessRevoked ||
            prev.actionTimestamp != curr.actionTimestamp,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop(false);
            return;
          }
          if (state.editorSuccess) {
            widget.bloc.add(const AnnouncementsFeedbackCleared());
            Navigator.of(context).pop(true);
            return;
          }
          if (state.editorMediaErrorCode != null) {
            SnackBarUtils.showError(
              context,
              l10n.attachmentInputErrorMessage(state.editorMediaErrorCode!),
            );
            widget.bloc.add(const AnnouncementsFeedbackCleared());
            return;
          }
          if (state.actionError != null &&
              state.actionError!.isNotEmpty &&
              state.editorFieldErrors.isEmpty) {
            SnackBarUtils.showError(context, state.actionError!);
            widget.bloc.add(const AnnouncementsFeedbackCleared());
          }
        },
        builder: (context, state) {
          final isSubmitEnabled =
              !state.isSubmitting && (!_isEditMode || _hasChanges);

          return Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppTextField(
                          key: const Key('announcement_title_field'),
                          controller: _titleController,
                          label: l10n.announcementTitleLabel,
                          hintText: l10n.announcementTitleHint,
                          textInputAction: TextInputAction.next,
                          maxLength: AnnouncementUiHelper.maxTitleLength,
                          hideCounter: true,
                          enabled: !state.isSubmitting,
                          errorText: state.firstEditorFieldError('title'),
                          validator: (v) {
                            final trimmed = v?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return l10n.announcementTitleRequiredError;
                            }
                            if (trimmed.length >
                                AnnouncementUiHelper.maxTitleLength) {
                              return l10n.announcementTitleMaxLengthError(
                                AnnouncementUiHelper.maxTitleLength,
                              );
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            '\u2066${_titleController.text.length}/${AnnouncementUiHelper.maxTitleLength}\u2069',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          key: const Key('announcement_content_field'),
                          controller: _contentController,
                          label: l10n.announcementContentLabel,
                          hintText: l10n.announcementContentHint,
                          minLines: 4,
                          maxLines: 7,
                          maxLength: AnnouncementUiHelper.maxContentLength,
                          hideCounter: true,
                          enabled: !state.isSubmitting,
                          errorText: state.firstEditorFieldError('content'),
                          validator: (v) {
                            final trimmed = v?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return l10n.announcementContentRequiredError;
                            }
                            if (trimmed.length >
                                AnnouncementUiHelper.maxContentLength) {
                              return l10n.announcementContentMaxLengthError(
                                AnnouncementUiHelper.maxContentLength,
                              );
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            '\u2066${_contentController.text.length}/${AnnouncementUiHelper.maxContentLength}\u2069',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AnnouncementAttachmentsEditorSection(
                          existingAttachments: _existingAttachments,
                          newAttachments: _newAttachments,
                          hasRemovedAttachments:
                              _removedAttachmentIds.isNotEmpty,
                          fieldError: state.firstEditorFieldError(
                            'attachments',
                          ),
                          isSubmitting: state.isSubmitting,
                          onRestoreRemoved: _restoreRemovedAttachments,
                          onRemoveExisting: _removeExistingAttachment,
                          onRemoveNew: _removeNewAttachment,
                          onPickFiles: _handlePickFiles,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppContentCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              SwitchListTile.adaptive(
                                key: const Key('announcement_pin_switch'),
                                title: Text(
                                  l10n.announcementPinOptionLabel,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                value: _isPinned,
                                onChanged: state.isSubmitting
                                    ? null
                                    : (v) => setState(() => _isPinned = v),
                              ),
                              const Divider(height: 1),
                              SwitchListTile.adaptive(
                                key: const Key(
                                  'announcement_allow_comments_switch',
                                ),
                                title: Text(
                                  l10n.announcementAllowCommentsOptionLabel,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                value: _allowComments,
                                onChanged: state.isSubmitting
                                    ? null
                                    : (v) => setState(() => _allowComments = v),
                              ),
                            ],
                          ),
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
                        key: const Key('announcement_editor_cancel_button'),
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
                          key: const Key('announcement_editor_submit_button'),
                          label: _isEditMode
                              ? l10n.saveChangesAction
                              : l10n.announcementPostAction,
                          loadingLabel: _isEditMode
                              ? l10n.savingChangesAction
                              : l10n.announcementPostingAction,
                          isLoading: state.isSubmitting,
                          onPressed: isSubmitEnabled ? _submit : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
