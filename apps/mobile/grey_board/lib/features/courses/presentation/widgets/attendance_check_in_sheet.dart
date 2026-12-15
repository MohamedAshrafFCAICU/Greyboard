import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/services/app_lifecycle_notifier.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_attendance_inputs.dart';
import '../bloc/course_attendance_bloc.dart';
import '../bloc/course_attendance_event.dart';
import '../bloc/course_attendance_state.dart';
import '../utils/attendance_ui_helper.dart';
import 'attendance_qr_scanner_view.dart';
import 'attendance_sheet_parts.dart';

typedef AttendanceCameraScannerBuilder = Widget Function(
  BuildContext context, {
  required bool isSubmitting,
  required ValueChanged<String> onCodeDetected,
  required VoidCallback onSwitchToManual,
});

/// Modal bottom sheet for Student attendance check-in (`POST .../scan`),
/// supporting both native camera QR scanning and manual 8-character code entry.
class AttendanceCheckInSheet extends StatefulWidget {
  final String courseId;
  final AppLifecycleNotifier? lifecycleNotifier;
  final AttendanceCameraScannerBuilder? cameraScannerBuilder;

  const AttendanceCheckInSheet({
    super.key,
    required this.courseId,
    this.lifecycleNotifier,
    this.cameraScannerBuilder,
  });

  static Future<bool?> show(
    BuildContext context, {
    required CourseAttendanceBloc bloc,
    required String courseId,
    AppLifecycleNotifier? lifecycleNotifier,
    AttendanceCameraScannerBuilder? cameraScannerBuilder,
  }) {
    return AppEditorSheet.show<bool>(
      context: context,
      title: context.l10n.attendanceCheckInSheetTitle,
      child: BlocProvider<CourseAttendanceBloc>.value(
        value: bloc,
        child: AttendanceCheckInSheet(
          courseId: courseId,
          lifecycleNotifier: lifecycleNotifier,
          cameraScannerBuilder: cameraScannerBuilder,
        ),
      ),
    );
  }

  /// Opens [AttendanceCheckInSheet] and displays the check-in confirmation
  /// toast once the modal sheet dismisses cleanly.
  static Future<void> showAndCheckIn(
    BuildContext context, {
    required CourseAttendanceBloc bloc,
    required String courseId,
    AppLifecycleNotifier? lifecycleNotifier,
    AttendanceCameraScannerBuilder? cameraScannerBuilder,
  }) async {
    final succeeded = await show(
      context,
      bloc: bloc,
      courseId: courseId,
      lifecycleNotifier: lifecycleNotifier,
      cameraScannerBuilder: cameraScannerBuilder,
    );
    if (succeeded != true || !context.mounted) return;
    SnackBarUtils.showSuccess(
      context,
      context.l10n.attendanceCheckInSuccessToast,
    );
    bloc.add(const CourseAttendanceFeedbackCleared());
  }

  @override
  State<AttendanceCheckInSheet> createState() => _AttendanceCheckInSheetState();
}

class _AttendanceCheckInSheetState extends State<AttendanceCheckInSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeCtrl;
  late bool _useCameraMode;
  bool _submitted = false;
  DateTime? _submitTimestamp;

  static bool get _defaultToCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController();
    _useCameraMode = _defaultToCamera;
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  void _setMode({required bool useCamera}) {
    if (_useCameraMode == useCamera) return;
    if (useCamera) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    setState(() => _useCameraMode = useCamera);
  }

  void _submitCode(String rawCode) {
    final normalized = rawCode.trim().toUpperCase();
    setState(() {
      _submitted = true;
      _submitTimestamp = DateTime.now();
    });
    context.read<CourseAttendanceBloc>().add(
      CourseAttendanceScanCodeRequested(
        ScanAttendanceCodeInput(courseId: widget.courseId, code: normalized),
      ),
    );
  }

  void _handleManualSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _submitCode(_codeCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocConsumer<CourseAttendanceBloc, CourseAttendanceState>(
      listenWhen: (prev, curr) =>
          _submitted &&
          prev.actionTimestamp != curr.actionTimestamp &&
          curr.lastMutation == CourseAttendanceMutationKind.checkedIn,
      listener: (context, state) {
        Navigator.of(context).pop(true);
      },
      builder: (context, state) {
        final showError =
            _submitted &&
            !state.isCheckingIn &&
            state.actionError != null &&
            state.actionTimestamp != null &&
            (_submitTimestamp == null ||
                !state.actionTimestamp!.isBefore(_submitTimestamp!));
        final errorText = showError
            ? AttendanceUiHelper.resolveError(
                state.actionErrorCode,
                state.actionError,
                l10n,
              )
            : null;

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
                    AttendanceCheckInModeSwitch(
                      useCameraMode: _useCameraMode,
                      enabled: !state.isCheckingIn,
                      onChanged: (v) => _setMode(useCamera: v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (errorText != null) ...[
                      AttendanceInlineErrorBanner(
                        key: const Key('attendance_checkin_error'),
                        message: errorText,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    ClipRect(
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: _useCameraMode
                            ? _buildScanner(context, state.isCheckingIn)
                            : _buildManualForm(context, theme, state),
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
                    label: l10n.cancel,
                    variant: AppButtonVariant.outline,
                    isFullWidth: false,
                    onPressed: state.isCheckingIn
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                  if (!_useCameraMode) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppActionButton(
                        key: const Key('attendance_checkin_submit'),
                        label: l10n.attendanceCheckInSubmitAction,
                        loadingLabel: l10n.attendanceCheckInSubmittingLabel,
                        icon: AppIcons.check,
                        isLoading: state.isCheckingIn,
                        onPressed: state.isCheckingIn
                            ? null
                            : _handleManualSubmit,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildScanner(BuildContext context, bool isSubmitting) {
    void onDetected(String detected) {
      if (!isSubmitting) _submitCode(detected);
    }

    void onManual() => _setMode(useCamera: false);

    final custom = widget.cameraScannerBuilder;
    if (custom != null) {
      return custom(
        context,
        isSubmitting: isSubmitting,
        onCodeDetected: onDetected,
        onSwitchToManual: onManual,
      );
    }
    return AttendanceQrScannerView(
      isSubmitting: isSubmitting,
      onCodeDetected: onDetected,
      onSwitchToManual: onManual,
      lifecycleNotifier: widget.lifecycleNotifier,
    );
  }

  Widget _buildManualForm(
    BuildContext context,
    ThemeData theme,
    CourseAttendanceState state,
  ) {
    final l10n = context.l10n;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            key: const Key('attendance_checkin_code_field'),
            controller: _codeCtrl,
            label: l10n.attendanceCheckInCodeLabel,
            hintText: l10n.attendanceCheckInCodeHint,
            maxLength: AttendanceUiHelper.attendanceCodeLength,
            hideCounter: true,
            autofocus: true,
            enabled: !state.isCheckingIn,
            textInputAction: TextInputAction.done,
            textStyle: theme.textTheme.titleMedium?.copyWith(
              fontFamily: AppConstants.jetBrainsMonoFontFamily,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
            onFieldSubmitted: (_) => _handleManualSubmit(),
            validator: (v) {
              final trimmed = v?.trim() ?? '';
              if (trimmed.isEmpty) return l10n.attendanceValidationCodeRequired;
              if (!AttendanceUiHelper.attendanceCodePattern.hasMatch(trimmed)) {
                return l10n.attendanceValidationCodeInvalid;
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.attendanceCheckInCodeHelper,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
