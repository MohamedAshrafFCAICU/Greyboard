import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/course_attachment_picker.dart';
import '../../domain/entities/attachment_upload_input.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_assignment_inputs.dart';
import '../bloc/classwork_bloc.dart';
import '../bloc/classwork_event.dart';
import '../utils/classwork_ui_helper.dart';
import 'announcement_editor_sheet.dart';
import 'assignment_editor_parts.dart';
import 'assignment_editor_sections.dart';

/// Modal editor sheet for creating or editing a course assignment.
class AssignmentEditorSheet extends StatefulWidget {
  final String courseId;
  final ClassworkBloc bloc;
  final CourseAssignment? initialAssignment;
  final AnnouncementAttachmentPickerCallback? pickAttachments;

  const AssignmentEditorSheet({
    super.key,
    required this.courseId,
    required this.bloc,
    this.initialAssignment,
    this.pickAttachments,
  });

  static Future<void> showAndCreate(
    BuildContext context, {
    required String courseId,
    required ClassworkBloc bloc,
    AnnouncementAttachmentPickerCallback? pickAttachments,
  }) async {
    final l10n = context.l10n;
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.classworkNewAssignmentAction,
      child: AssignmentEditorSheet(
        courseId: courseId,
        bloc: bloc,
        pickAttachments: pickAttachments,
      ),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(context, l10n.classworkAssignmentCreatedToast);
      bloc.add(const ClassworkFeedbackCleared());
    }
  }

  static Future<void> showAndEdit(
    BuildContext context, {
    required String courseId,
    required ClassworkBloc bloc,
    required CourseAssignment initialAssignment,
    AnnouncementAttachmentPickerCallback? pickAttachments,
  }) async {
    final l10n = context.l10n;
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.classworkEditAssignmentTitle,
      child: AssignmentEditorSheet(
        courseId: courseId,
        bloc: bloc,
        initialAssignment: initialAssignment,
        pickAttachments: pickAttachments,
      ),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(context, l10n.classworkAssignmentUpdatedToast);
      bloc.add(const ClassworkFeedbackCleared());
    }
  }

  @override
  State<AssignmentEditorSheet> createState() => _AssignmentEditorSheetState();
}

class _AssignmentEditorSheetState extends State<AssignmentEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _instructionsController;
  late final TextEditingController _maxPointsController;
  late final TextEditingController _lateDaysController;
  late final TextEditingController _latePercentController;
  late final TextEditingController _plagiarismThresholdController;

  late DateTime _dueLocal;
  late bool _allowLateSubmission;
  late bool _checkPlagiarism;
  late List<AssignmentAttachment> _existingAttachments;
  final List<String> _removedAttachmentIds = <String>[];
  final List<AttachmentUploadInput> _newAttachments = <AttachmentUploadInput>[];
  final Set<String> _stagedPaths = <String>{};
  String? _dueDateError;

  bool get _isEditMode => widget.initialAssignment != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAssignment;
    final nowLocal = DateTime.now();
    _titleController = TextEditingController(text: initial?.title ?? '');
    _instructionsController = TextEditingController(
      text: initial?.instructions ?? '',
    );
    _maxPointsController = TextEditingController(
      text: initial != null
          ? ClassworkUiHelper.formatNumericValue(initial.maxPoints)
          : '',
    );
    _lateDaysController = TextEditingController(
      text: initial?.latePenaltyDurationDays?.toString() ?? '',
    );
    _latePercentController = TextEditingController(
      text: initial?.latePenaltyPercentagePerDay != null
          ? ClassworkUiHelper.formatNumericValue(
              initial!.latePenaltyPercentagePerDay!,
            )
          : '',
    );
    _plagiarismThresholdController = TextEditingController(
      text: initial?.plagiarismRiskThreshold != null
          ? ClassworkUiHelper.formatNumericValue(
              initial!.plagiarismRiskThreshold!,
            )
          : '',
    );
    _dueLocal = initial != null
        ? initial.dueDate.toLocal()
        : DateTime(nowLocal.year, nowLocal.month, nowLocal.day + 7, 23, 59);
    _allowLateSubmission = initial?.allowLateSubmission ?? false;
    _checkPlagiarism = initial?.checkPlagiarism ?? false;
    _existingAttachments = List<AssignmentAttachment>.of(
      initial?.attachments ?? const <AssignmentAttachment>[],
    );
  }

  @override
  void dispose() {
    unawaited(CourseAttachmentPicker.cleanupStagedFiles(_stagedPaths));
    _titleController.dispose();
    _instructionsController.dispose();
    _maxPointsController.dispose();
    _lateDaysController.dispose();
    _latePercentController.dispose();
    _plagiarismThresholdController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final firstDate = DateTime(now.year, now.month, now.day);
    final lastDate = DateTime(CalendarGridHelper.maxCalendarYear, 12, 31);
    final picked = await showDatePicker(
      context: context,
      initialDate: CalendarGridHelper.clampDate(_dueLocal, firstDate, lastDate),
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDateError = null;
      _dueLocal = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dueLocal.hour,
        _dueLocal.minute,
      );
    });
  }

  Future<void> _pickDueTime() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _dueLocal.hour, minute: _dueLocal.minute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDateError = null;
      _dueLocal = DateTime(
        _dueLocal.year,
        _dueLocal.month,
        _dueLocal.day,
        picked.hour,
        picked.minute,
      );
    });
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
        if (file.filePath.isNotEmpty) _stagedPaths.add(file.filePath);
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

  void _removeExistingAttachment(String id) {
    setState(() {
      _existingAttachments.removeWhere((a) => a.id == id);
      if (!_removedAttachmentIds.contains(id)) _removedAttachmentIds.add(id);
    });
  }

  void _restoreRemovedAttachments() {
    final initial = widget.initialAssignment?.attachments;
    if (initial == null) return;
    setState(() {
      _existingAttachments = List<AssignmentAttachment>.of(initial);
      _removedAttachmentIds.clear();
    });
  }

  void _removeNewAttachment(int index) {
    final removed = _newAttachments[index];
    setState(() => _newAttachments.removeAt(index));
    if (removed.filePath.isNotEmpty) {
      _stagedPaths.remove(removed.filePath);
      unawaited(CourseAttachmentPicker.cleanupStagedFiles([removed.filePath]));
    }
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final formValid = _formKey.currentState?.validate() ?? false;
    final isFuture = _dueLocal.toUtc().isAfter(DateTime.now().toUtc());
    setState(() {
      _dueDateError = isFuture ? null : l10n.classworkDueDateFutureError;
    });
    if (!formValid || !isFuture) return;

    final maxPoints = ArabicNumberUtils.tryParseDouble(
      _maxPointsController.text,
    )!;
    final lateDays = _allowLateSubmission
        ? ArabicNumberUtils.tryParseInt(_lateDaysController.text)
        : null;
    final latePercent = _allowLateSubmission
        ? ArabicNumberUtils.tryParseDouble(_latePercentController.text)
        : null;
    final threshold = _checkPlagiarism
        ? ArabicNumberUtils.tryParseDouble(_plagiarismThresholdController.text)
        : null;
    final instructions = _instructionsController.text.trim();
    final normalizedInstructions = instructions.isEmpty ? null : instructions;

    if (_isEditMode) {
      final initial = widget.initialAssignment!;
      widget.bloc.add(
        ClassworkUpdateAssignmentRequested(
          UpdateAssignmentInput(
            courseId: widget.courseId,
            assignmentId: initial.id,
            title: _titleController.text.trim(),
            instructions: normalizedInstructions,
            dueDateUtc: _dueLocal.toUtc(),
            maxPoints: maxPoints,
            allowLateSubmission: _allowLateSubmission,
            latePenaltyDurationDays: lateDays,
            latePenaltyPercentagePerDay: latePercent,
            checkPlagiarism: _checkPlagiarism,
            plagiarismRiskThreshold: threshold,
            isAutoGraded: initial.isAutoGraded,
            removeAttachmentIds: List<String>.unmodifiable(
              _removedAttachmentIds,
            ),
            newAttachments: List<AttachmentUploadInput>.unmodifiable(
              _newAttachments,
            ),
          ),
        ),
      );
      return;
    }

    widget.bloc.add(
      ClassworkCreateAssignmentRequested(
        CreateAssignmentInput(
          courseId: widget.courseId,
          title: _titleController.text.trim(),
          instructions: normalizedInstructions,
          dueDateUtc: _dueLocal.toUtc(),
          maxPoints: maxPoints,
          allowLateSubmission: _allowLateSubmission,
          latePenaltyDurationDays: lateDays,
          latePenaltyPercentagePerDay: latePercent,
          checkPlagiarism: _checkPlagiarism,
          plagiarismRiskThreshold: threshold,
          isAutoGraded: false,
          attachments: List<AttachmentUploadInput>.unmodifiable(
            _newAttachments,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPastDueEdit =
        _isEditMode &&
        widget.initialAssignment!.isPastDueAt(DateTime.now().toUtc());

    return AssignmentEditorBlocShell(
      bloc: widget.bloc,
      builder: (context, state) => Form(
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
                    if (isPastDueEdit) const AssignmentPastDueEditBanner(),
                    AssignmentPrimaryFieldsSection(
                      titleController: _titleController,
                      instructionsController: _instructionsController,
                      maxPointsController: _maxPointsController,
                      dueLocal: _dueLocal,
                      dueDateError: _dueDateError,
                      state: state,
                      onPickDueDate: _pickDueDate,
                      onPickDueTime: _pickDueTime,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AssignmentEditorPolicyCard(
                      allowLateSubmission: _allowLateSubmission,
                      checkPlagiarism: _checkPlagiarism,
                      enabled: !state.isSubmitting,
                      lateDaysController: _lateDaysController,
                      latePercentController: _latePercentController,
                      plagiarismThresholdController:
                          _plagiarismThresholdController,
                      onAllowLateChanged: (v) =>
                          setState(() => _allowLateSubmission = v),
                      onCheckPlagiarismChanged: (v) =>
                          setState(() => _checkPlagiarism = v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AssignmentAttachmentsEditorSection(
                      existingAttachments: _existingAttachments,
                      newAttachments: _newAttachments,
                      hasRemovedAttachments: _removedAttachmentIds.isNotEmpty,
                      fieldError: state.firstEditorFieldError('attachments'),
                      isSubmitting: state.isSubmitting,
                      onRestoreRemoved: _restoreRemovedAttachments,
                      onRemoveExisting: _removeExistingAttachment,
                      onRemoveNew: _removeNewAttachment,
                      onPickFiles: _handlePickFiles,
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            AssignmentEditorActionBar(
              isEditMode: _isEditMode,
              isSubmitting: state.isSubmitting,
              onCancel: () => Navigator.of(context).pop(false),
              onSubmit: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
