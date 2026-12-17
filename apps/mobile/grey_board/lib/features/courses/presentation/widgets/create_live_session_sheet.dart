import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/course_live_session.dart';
import '../bloc/course_live_sessions_bloc.dart';
import '../bloc/course_live_sessions_event.dart';
import '../bloc/course_live_sessions_state.dart';
import '../utils/live_session_ui_helper.dart';
import 'create_live_session_options_section.dart';

class CreateLiveSessionOutcome {
  final bool created;
  final bool accessRevoked;

  const CreateLiveSessionOutcome({
    this.created = false,
    this.accessRevoked = false,
  });
}

class CreateLiveSessionSheet extends StatefulWidget {
  final String courseId;
  final CourseLiveSessionsBloc bloc;

  const CreateLiveSessionSheet({
    super.key,
    required this.courseId,
    required this.bloc,
  });

  static Future<void> showAndCreate(
    BuildContext context, {
    required String courseId,
    required CourseLiveSessionsBloc bloc,
    VoidCallback? onAccessRevoked,
  }) async {
    final outcome = await AppEditorSheet.show<CreateLiveSessionOutcome>(
      context: context,
      title: context.l10n.liveSessionCreateTitle,
      child: CreateLiveSessionSheet(courseId: courseId, bloc: bloc),
    );
    if (!context.mounted || outcome == null) return;
    if (outcome.accessRevoked) {
      onAccessRevoked?.call();
      return;
    }
    if (outcome.created) {
      SnackBarUtils.showSuccess(context, context.l10n.liveSessionCreatedToast);
      if (!bloc.isClosed) {
        bloc.add(const CourseLiveSessionsFeedbackCleared());
      }
    }
  }

  @override
  State<CreateLiveSessionSheet> createState() => _CreateLiveSessionSheetState();
}

class _CreateLiveSessionSheetState extends State<CreateLiveSessionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _startImmediately = true;
  bool _enableWatermark = true;
  bool _isStrictProtected = false;
  late DateTime _scheduledLocal;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _scheduledLocal = DateTime(now.year, now.month, now.day, now.hour + 1, 0);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledLocal,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _scheduledLocal = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _scheduledLocal.hour,
        _scheduledLocal.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledLocal),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _scheduledLocal = DateTime(
        _scheduledLocal.year,
        _scheduledLocal.month,
        _scheduledLocal.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final desc = _descriptionController.text.trim();
    widget.bloc.add(
      CourseLiveSessionCreateSubmitted(
        CreateLiveSessionInput(
          courseId: widget.courseId,
          title: _titleController.text.trim(),
          description: desc.isEmpty ? null : desc,
          scheduledAtUtc: _startImmediately ? null : _scheduledLocal.toUtc(),
          startImmediately: _startImmediately,
          isStrictProtected: _isStrictProtected,
          enableWatermark: _enableWatermark,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocConsumer<CourseLiveSessionsBloc, CourseLiveSessionsState>(
      bloc: widget.bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (state.accessRevoked) {
          Navigator.of(context)
              .pop(const CreateLiveSessionOutcome(accessRevoked: true));
          return;
        }
        if (state.actionMessage == CourseLiveSessionsBloc.createdMessageKey) {
          Navigator.of(context)
              .pop(const CreateLiveSessionOutcome(created: true));
        }
      },
      builder: (context, state) {
        final enabled = !state.isCreating;
        final inlineError = state.actionError;

        return SingleChildScrollView(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppLayout.bottomSheetClearance(context),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (inlineError != null && inlineError.trim().isNotEmpty) ...[
                  AppContentCard(
                    color: theme.colorScheme.error.withValues(alpha: 0.1),
                    borderColor: theme.colorScheme.error.withValues(alpha: 0.4),
                    padding: const EdgeInsets.all(AppSpacing.sm + 2),
                    child: Text(
                      LiveSessionUiHelper.resolveError(
                        state.actionErrorCode,
                        inlineError,
                        l10n,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppTextField(
                  key: const Key('live_session_title_field'),
                  controller: _titleController,
                  label: l10n.liveSessionTitleLabel,
                  hintText: l10n.liveSessionTitleHint,
                  maxLength: LiveSessionUiHelper.maxTitleLength,
                  hideCounter: true,
                  enabled: enabled,
                  textInputAction: TextInputAction.next,
                  errorText: state.firstFieldError('title'),
                  validator: (v) {
                    final trimmed = v?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return l10n.liveSessionTitleRequiredError;
                    }
                    if (trimmed.length > LiveSessionUiHelper.maxTitleLength) {
                      return l10n.liveSessionTitleMaxLengthError(
                        LiveSessionUiHelper.maxTitleLength,
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  key: const Key('live_session_description_field'),
                  controller: _descriptionController,
                  label: l10n.liveSessionDescriptionLabel,
                  hintText: l10n.liveSessionDescriptionHint,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: LiveSessionUiHelper.maxDescriptionLength,
                  hideCounter: true,
                  enabled: enabled,
                  errorText: state.firstFieldError('description'),
                ),
                const SizedBox(height: AppSpacing.md),
                CreateLiveSessionOptionsSection(
                  enabled: enabled,
                  startImmediately: _startImmediately,
                  scheduledLocal: _scheduledLocal,
                  enableWatermark: _enableWatermark,
                  isStrictProtected: _isStrictProtected,
                  onStartImmediatelyChanged: (v) =>
                      setState(() => _startImmediately = v),
                  onEnableWatermarkChanged: (v) =>
                      setState(() => _enableWatermark = v),
                  onStrictProtectedChanged: (v) =>
                      setState(() => _isStrictProtected = v),
                  onPickDate: _pickDate,
                  onPickTime: _pickTime,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppActionButton(
                  key: const Key('live_session_create_submit'),
                  label: l10n.liveSessionCreateSubmitAction,
                  icon: AppIcons.liveSessions,
                  isLoading: state.isCreating,
                  onPressed: enabled ? _submit : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
