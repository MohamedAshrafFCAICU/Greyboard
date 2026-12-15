import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_number_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_attendance.dart';
import '../../domain/entities/course_attendance_inputs.dart';
import '../bloc/course_attendance_bloc.dart';
import '../bloc/course_attendance_event.dart';
import '../bloc/course_attendance_state.dart';
import '../utils/attendance_ui_helper.dart';
import 'attendance_qr_display_dialog.dart';
import 'attendance_sheet_parts.dart';

/// Modal bottom sheet for generating an attendance QR session (`POST .../generate`).
class AttendanceGenerateQrSheet extends StatefulWidget {
  final String courseId;
  final List<String> existingTopicNames;
  final String? initialTopicName;

  const AttendanceGenerateQrSheet({
    super.key,
    required this.courseId,
    required this.existingTopicNames,
    this.initialTopicName,
  });

  static Future<GeneratedAttendanceQr?> show(
    BuildContext context, {
    required CourseAttendanceBloc bloc,
    required String courseId,
    required List<String> existingTopicNames,
    String? initialTopicName,
  }) {
    return AppEditorSheet.show<GeneratedAttendanceQr>(
      context: context,
      title: context.l10n.attendanceGenerateQrSheetTitle,
      child: BlocProvider<CourseAttendanceBloc>.value(
        value: bloc,
        child: AttendanceGenerateQrSheet(
          courseId: courseId,
          existingTopicNames: existingTopicNames,
          initialTopicName: initialTopicName,
        ),
      ),
    );
  }

  /// Opens [AttendanceGenerateQrSheet] and, upon generation, clears the
  /// transient Tier-1 state and opens [AttendanceQrDisplayDialog].
  static Future<void> showAndDisplayQr(
    BuildContext context, {
    required CourseAttendanceBloc bloc,
    required String courseId,
    required List<String> existingTopicNames,
    String? initialTopicName,
  }) async {
    final qr = await show(
      context,
      bloc: bloc,
      courseId: courseId,
      existingTopicNames: existingTopicNames,
      initialTopicName: initialTopicName,
    );
    if (!context.mounted || qr == null) return;
    bloc.add(const CourseAttendanceActiveQrCleared());
    await AttendanceQrDisplayDialog.show(
      context,
      qr: qr,
      onRegenerate: () {
        if (!context.mounted) return;
        showAndDisplayQr(
          context,
          bloc: bloc,
          courseId: courseId,
          existingTopicNames: bloc.state.topics
              .map((t) => t.topicName)
              .toList(growable: false),
          initialTopicName: qr.topicName,
        );
      },
    );
  }

  @override
  State<AttendanceGenerateQrSheet> createState() =>
      _AttendanceGenerateQrSheetState();
}

class _AttendanceGenerateQrSheetState extends State<AttendanceGenerateQrSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _topicCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _expectedCtrl;
  late final TextEditingController _pointsCtrl;
  bool _submitted = false;
  DateTime? _submitTimestamp;

  @override
  void initState() {
    super.initState();
    _topicCtrl = TextEditingController(text: widget.initialTopicName ?? '');
    _durationCtrl = TextEditingController();
    _expectedCtrl = TextEditingController();
    _pointsCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _topicCtrl.dispose();
    _durationCtrl.dispose();
    _expectedCtrl.dispose();
    _pointsCtrl.dispose();
    super.dispose();
  }

  bool get _isNewTopic {
    final entered = _topicCtrl.text.trim().toLowerCase();
    if (entered.isEmpty) return false;
    return !widget.existingTopicNames.any(
      (name) => name.trim().toLowerCase() == entered,
    );
  }

  void _selectExistingTopic(String topicName) {
    setState(() {
      _topicCtrl.text = topicName;
      _pointsCtrl.clear();
    });
  }

  void _handleSubmit() {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final duration = ArabicNumberUtils.tryParseInt(_durationCtrl.text.trim());
    final expected = ArabicNumberUtils.tryParseInt(_expectedCtrl.text.trim());
    final points = _isNewTopic
        ? ArabicNumberUtils.tryParseDouble(_pointsCtrl.text.trim())
        : null;

    if (duration == null || expected == null) return;
    if (_isNewTopic && points == null) return;

    setState(() {
      _submitted = true;
      _submitTimestamp = DateTime.now();
    });

    context.read<CourseAttendanceBloc>().add(
      CourseAttendanceGenerateQrRequested(
        GenerateAttendanceQrInput(
          courseId: widget.courseId,
          topicName: _topicCtrl.text.trim(),
          durationInMinutes: duration,
          expectedNumberOfStudents: expected,
          points: points,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocConsumer<CourseAttendanceBloc, CourseAttendanceState>(
      listenWhen: (prev, curr) =>
          prev.isGeneratingQr && !curr.isGeneratingQr && _submitted,
      listener: (context, state) {
        if (state.lastMutation == CourseAttendanceMutationKind.qrGenerated &&
            state.activeQr != null) {
          Navigator.of(context).pop(state.activeQr);
        }
      },
      builder: (context, state) {
        final showErrorBanner =
            _submitted &&
            !state.isGeneratingQr &&
            state.actionError != null &&
            state.actionTimestamp != null &&
            (_submitTimestamp == null ||
                !state.actionTimestamp!.isBefore(_submitTimestamp!));
        final errorBannerText = showErrorBanner
            ? AttendanceUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              )
            : null;
        final enteredLower = _topicCtrl.text.trim().toLowerCase();

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (errorBannerText != null) ...[
                        AttendanceInlineErrorBanner(message: errorBannerText),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (widget.existingTopicNames.isNotEmpty) ...[
                        Text(
                          l10n.attendanceExistingTopicsLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            for (final name in widget.existingTopicNames)
                              AttendanceTopicQuickChip(
                                label: name,
                                selected:
                                    name.trim().toLowerCase() == enteredLower,
                                enabled: !state.isGeneratingQr,
                                onTap: () => _selectExistingTopic(name),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      AppTextField(
                        key: const Key('attendance_topic_name_field'),
                        controller: _topicCtrl,
                        label: l10n.attendanceTopicNameLabel,
                        hintText: l10n.attendanceTopicNameHint,
                        maxLength: AttendanceUiHelper.maxTopicNameLength,
                        hideCounter: true,
                        enabled: !state.isGeneratingQr,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final trimmed = v?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return l10n.attendanceValidationTopicRequired;
                          }
                          if (trimmed.length >
                              AttendanceUiHelper.maxTopicNameLength) {
                            return l10n.attendanceValidationTopicMaxLength;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppNumberField(
                        key: const Key('attendance_duration_field'),
                        controller: _durationCtrl,
                        label: l10n.attendanceDurationLabel,
                        hint: l10n.attendanceDurationHint,
                        allowDecimal: false,
                        min: 1,
                        max: AttendanceUiHelper.maxDurationMinutes,
                        enabled: !state.isGeneratingQr,
                        textInputAction: TextInputAction.next,
                        padding: EdgeInsets.zero,
                        requiredErrorMessage:
                            l10n.attendanceValidationDurationInvalid,
                        minErrorMessage:
                            l10n.attendanceValidationDurationInvalid,
                        maxErrorMessage:
                            l10n.attendanceValidationDurationInvalid,
                        invalidErrorMessage:
                            l10n.attendanceValidationDurationInvalid,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppNumberField(
                        key: const Key('attendance_expected_students_field'),
                        controller: _expectedCtrl,
                        label: l10n.attendanceExpectedStudentsLabel,
                        hint: l10n.attendanceExpectedStudentsHint,
                        allowDecimal: false,
                        min: 1,
                        enabled: !state.isGeneratingQr,
                        textInputAction: _isNewTopic
                            ? TextInputAction.next
                            : TextInputAction.done,
                        padding: EdgeInsets.zero,
                        requiredErrorMessage:
                            l10n.attendanceValidationExpectedInvalid,
                        minErrorMessage:
                            l10n.attendanceValidationExpectedInvalid,
                        invalidErrorMessage:
                            l10n.attendanceValidationExpectedInvalid,
                      ),
                      ClipRect(
                        child: AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          alignment: AlignmentDirectional.topCenter,
                          child: _isNewTopic
                              ? Padding(
                                  padding: const EdgeInsets.only(
                                    top: AppSpacing.md,
                                  ),
                                  child: AppNumberField(
                                    key: const Key('attendance_points_field'),
                                    controller: _pointsCtrl,
                                    label: l10n.attendancePointsLabel,
                                    hint: l10n.attendancePointsHint,
                                    helperText:
                                        l10n.attendancePointsRequiredHint,
                                    allowDecimal: true,
                                    maxDecimalPlaces: 2,
                                    min: AttendanceUiHelper.minPoints,
                                    max: AttendanceUiHelper.maxPoints,
                                    enabled: !state.isGeneratingQr,
                                    textInputAction: TextInputAction.done,
                                    padding: EdgeInsets.zero,
                                    requiredErrorMessage:
                                        l10n.attendanceValidationPointsRequired,
                                    minErrorMessage:
                                        l10n.attendanceValidationPointsInvalid,
                                    maxErrorMessage:
                                        l10n.attendanceValidationPointsInvalid,
                                    invalidErrorMessage:
                                        l10n.attendanceValidationPointsInvalid,
                                  ),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                      ),
                    ],
                  ),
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
                    label: l10n.cancel,
                    variant: AppButtonVariant.outline,
                    isFullWidth: false,
                    onPressed: state.isGeneratingQr
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppActionButton(
                      key: const Key('attendance_generate_qr_submit'),
                      label: l10n.attendanceGenerateSubmitAction,
                      loadingLabel: l10n.attendanceGeneratingLabel,
                      icon: AppIcons.qrCode,
                      isLoading: state.isGeneratingQr,
                      onPressed: state.isGeneratingQr ? null : _handleSubmit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
