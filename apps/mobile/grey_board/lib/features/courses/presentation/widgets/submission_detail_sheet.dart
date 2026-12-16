import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/media_player_screen.dart';
import '../../../../core/widgets/secure_attachment_viewer_screen.dart';
import '../../domain/entities/assignment_submission.dart';
import '../bloc/assignment_submissions_bloc.dart';
import '../bloc/assignment_submissions_event.dart';
import '../bloc/assignment_submissions_state.dart';
import '../utils/classwork_ui_helper.dart';
import 'submission_detail_attachments_section.dart';

/// Modal sheet showing an instructor's view of a student's submission, submitted
/// attachments (`SecureAttachmentViewerScreen` / `MediaPlayerScreen`), and an
/// inline `0..maxPoints` score input using the Root-Navigator Post-Pop Toast Pattern.
class SubmissionDetailSheet extends StatefulWidget {
  final AssignmentSubmissionsBloc bloc;
  final AssignmentSubmissionListItem item;
  final ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride;
  final ValueChanged<MediaPlayerArgs>? onOpenMediaOverride;

  const SubmissionDetailSheet({
    super.key,
    required this.bloc,
    required this.item,
    this.onOpenAttachmentOverride,
    this.onOpenMediaOverride,
  });

  static Future<void> showAndGrade(
    BuildContext context, {
    required AssignmentSubmissionsBloc bloc,
    required AssignmentSubmissionListItem item,
    ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride,
    ValueChanged<MediaPlayerArgs>? onOpenMediaOverride,
  }) async {
    final l10n = context.l10n;
    final saved = await AppEditorSheet.show<bool>(
      context: context,
      title: l10n.classworkSubmissionDetailTitle,
      child: SubmissionDetailSheet(
        bloc: bloc,
        item: item,
        onOpenAttachmentOverride: onOpenAttachmentOverride,
        onOpenMediaOverride: onOpenMediaOverride,
      ),
    );
    if (saved == true && context.mounted) {
      SnackBarUtils.showSuccess(context, l10n.classworkGradeAssignedToast);
      bloc.add(const AssignmentSubmissionsFeedbackCleared());
    }
  }

  @override
  State<SubmissionDetailSheet> createState() => _SubmissionDetailSheetState();
}

class _SubmissionDetailSheetState extends State<SubmissionDetailSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _scoreController;
  double? _initialGrade;
  bool _userEditedScore = false;

  @override
  void initState() {
    super.initState();
    _initialGrade = widget.item.grade;
    _scoreController = TextEditingController(
      text: _initialGrade != null
          ? ClassworkUiHelper.formatNumericValue(_initialGrade!)
          : '',
    );
    _scoreController.addListener(_onScoreChanged);
    widget.bloc.add(
      AssignmentSubmissionDetailRequested(widget.item.submissionId),
    );
  }

  void _onScoreChanged() {
    if (!mounted) return;
    setState(() => _userEditedScore = true);
  }

  @override
  void dispose() {
    _scoreController.removeListener(_onScoreChanged);
    _scoreController.dispose();
    if (!widget.bloc.isClosed) {
      widget.bloc.add(const AssignmentSubmissionDetailCleared());
    }
    super.dispose();
  }

  void _openAttachment(
    BuildContext context,
    AssignmentSubmissionsState state,
    SubmissionAttachment attachment,
  ) {
    final course = state.course;
    final assignment = state.assignment;
    if (course == null || assignment == null) return;

    final resolved = SubmissionDetailAttachmentsSection.buildPreviewArgs(
      courseId: course.courseId,
      assignmentId: assignment.id,
      submissionId: widget.item.submissionId,
      attachment: attachment,
      preventRecording: course.preventRecording,
      allowDeviceDownload: course.allowDeviceDownload,
    );

    if (resolved.mediaArgs != null) {
      final mediaArgs = resolved.mediaArgs!;
      if (widget.onOpenMediaOverride != null) {
        widget.onOpenMediaOverride!(mediaArgs);
        return;
      }
      if (GoRouter.maybeOf(context) != null) {
        context.push(
          AppRouter.mediaPlayerLocation(course.courseId),
          extra: mediaArgs,
        );
      } else {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => MediaPlayerScreen(args: mediaArgs),
          ),
        );
      }
      return;
    }

    final args = resolved.attachmentArgs!;
    if (widget.onOpenAttachmentOverride != null) {
      widget.onOpenAttachmentOverride!(args);
      return;
    }
    if (GoRouter.maybeOf(context) != null) {
      context.push(
        AppRouter.attachmentPreviewLocation(course.courseId),
        extra: args,
      );
    } else {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => SecureAttachmentViewerScreen(args: args),
        ),
      );
    }
  }

  bool _hasValidChangedScore(AssignmentSubmissionsState state) {
    if (!state.canGrade) return false;
    final parsed = ArabicNumberUtils.tryParseDouble(_scoreController.text);
    final maxPoints = state.assignment?.maxPoints;
    if (parsed == null ||
        parsed < 0 ||
        (maxPoints != null && parsed > maxPoints)) {
      return false;
    }
    final baseline = state.selectedDetail?.grade ?? _initialGrade;
    return baseline == null || (parsed - baseline).abs() > 1e-6;
  }

  void _saveGrade(AssignmentSubmissionsState state) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_hasValidChangedScore(state)) return;
    final parsed = ArabicNumberUtils.tryParseDouble(_scoreController.text)!;
    widget.bloc.add(
      AssignmentSubmissionGradeSubmitted(
        submissionId: widget.item.submissionId,
        score: parsed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    return BlocProvider<AssignmentSubmissionsBloc>.value(
      value: widget.bloc,
      child: BlocConsumer<AssignmentSubmissionsBloc, AssignmentSubmissionsState>(
        listenWhen: (prev, curr) =>
            prev.actionTimestamp != curr.actionTimestamp ||
            prev.accessRevoked != curr.accessRevoked ||
            prev.selectedDetail != curr.selectedDetail,
        listener: (context, state) {
          if (state.accessRevoked) {
            Navigator.of(context).pop(false);
            return;
          }
          final hydratedGrade = state.selectedDetail?.grade;
          if (_initialGrade == null &&
              hydratedGrade != null &&
              !_userEditedScore) {
            _initialGrade = hydratedGrade;
            _scoreController.removeListener(_onScoreChanged);
            _scoreController.text = ClassworkUiHelper.formatNumericValue(
              hydratedGrade,
            );
            _scoreController.addListener(_onScoreChanged);
          }
          if (state.gradeSaveSuccess) {
            Navigator.of(context).pop(true);
            return;
          }
          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(
              context,
              ClassworkUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              ),
            );
            if (!widget.bloc.isClosed) {
              widget.bloc.add(const AssignmentSubmissionsFeedbackCleared());
            }
          }
        },
        builder: (context, state) {
          final detail = state.selectedDetail;
          final maxPoints = state.assignment?.maxPoints;
          final maxLabel = maxPoints != null
              ? ClassworkUiHelper.formatNumericValue(maxPoints)
              : '100';

          return Column(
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
                      AppContentCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              detail?.studentName ?? widget.item.studentName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if ((detail?.studentIdInCourse ??
                                    widget.item.studentIdInCourse) !=
                                null)
                              Text(
                                l10n.classworkStudentIdLabel(
                                  detail?.studentIdInCourse ??
                                      widget.item.studentIdInCourse!,
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              '\u2066${ClassworkUiHelper.formatDueDateTime(detail?.submissionDate ?? widget.item.submissionDate, localeTag)}\u2069',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (detail != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.xs + 2,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  if (detail.isLate)
                                    AppStatusBadge(
                                      label: detail.lateDurationMinutes != null
                                          ? l10n.classworkLateMinutesBadge(
                                              detail.lateDurationMinutes!,
                                            )
                                          : l10n.classworkLateBadge,
                                      icon: AppIcons.clock,
                                      variant: AppStatusBadgeVariant.warning,
                                    ),
                                  if (detail.isCheated)
                                    AppStatusBadge(
                                      label: l10n.classworkFlaggedBadge,
                                      icon: AppIcons.flag,
                                      variant: AppStatusBadgeVariant.danger,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SubmissionDetailAttachmentsSection(
                        state: state,
                        detail: detail,
                        submissionId: widget.item.submissionId,
                        onOpenAttachment: (ctx, att) =>
                            _openAttachment(ctx, state, att),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Form(
                        key: _formKey,
                        child: AppNumberField(
                          key: const Key('submission_detail_score_field'),
                          controller: _scoreController,
                          label: l10n.classworkScoreLabel,
                          hint: l10n.classworkScoreHint(maxLabel),
                          width: double.infinity,
                          isRequired: true,
                          min: 0,
                          max: maxPoints,
                          maxDecimalPlaces: 2,
                          enabled: state.canGrade && !state.isSavingGrade,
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
                child: !state.canGrade
                    ? AppActionButton(
                        key: const Key('submission_detail_close_button'),
                        label: l10n.close,
                        variant: AppButtonVariant.outline,
                        isFullWidth: true,
                        onPressed: state.isSavingGrade
                            ? null
                            : () => Navigator.of(context).pop(false),
                      )
                    : Row(
                        children: [
                          AppActionButton(
                            key: const Key('submission_detail_close_button'),
                            label: l10n.close,
                            variant: AppButtonVariant.outline,
                            isFullWidth: false,
                            onPressed: state.isSavingGrade
                                ? null
                                : () => Navigator.of(context).pop(false),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppActionButton(
                              key: const Key('submission_detail_save_button'),
                              label: l10n.classworkSaveGradeAction,
                              loadingLabel: l10n.classworkSavingGradeAction,
                              isLoading: state.isSavingGrade,
                              onPressed:
                                  _hasValidChangedScore(state) &&
                                      !state.isSavingGrade
                                  ? () => _saveGrade(state)
                                  : null,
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
