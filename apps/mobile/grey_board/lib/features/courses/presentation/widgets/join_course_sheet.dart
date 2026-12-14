import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_search_bar.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/join_course_result.dart';
import '../bloc/join_course_bloc.dart';
import '../bloc/join_course_event.dart';
import '../bloc/join_course_state.dart';
import '../utils/course_ui_helper.dart';
import 'join_course_dialogs.dart';
import 'public_course_catalog_section.dart';

/// Modal bottom sheet supporting both **Join by Code** and **Browse Public Courses**.
///
/// Scopes its own [JoinCourseBloc] inside the sheet so root-navigator bottom
/// sheets stay isolated. Pops with [JoinCourseResult] on `"Enrolled"` or
/// `"Waitlisted"`, while staying open on `StudentIdRequiredFailure`.
class JoinCourseSheet extends StatefulWidget {
  final JoinCourseBloc? bloc;

  const JoinCourseSheet({super.key, this.bloc});

  static Future<JoinCourseResult?> show(
    BuildContext context, {
    JoinCourseBloc? bloc,
  }) {
    return AppEditorSheet.show<JoinCourseResult>(
      context: context,
      title: context.l10n.joinCourseAction,
      child: JoinCourseSheet(bloc: bloc),
    );
  }

  @override
  State<JoinCourseSheet> createState() => _JoinCourseSheetState();
}

class _JoinCourseSheetState extends State<JoinCourseSheet> {
  late final JoinCourseBloc _bloc;
  late final bool _ownsBloc;
  final _codeController = TextEditingController();
  final _codeFormKey = GlobalKey<FormState>();
  bool _isPromptDialogOpen = false;
  bool _hasPoppedSheet = false;

  @override
  void initState() {
    super.initState();
    if (widget.bloc != null) {
      _bloc = widget.bloc!;
      _ownsBloc = false;
    } else {
      _bloc = sl<JoinCourseBloc>();
      _ownsBloc = true;
    }
    _bloc.add(const JoinPublicCatalogLoadRequested());
  }

  @override
  void dispose() {
    _codeController.dispose();
    if (_ownsBloc) {
      _bloc.close();
    }
    super.dispose();
  }

  void _submitJoinByCode() {
    if (!(_codeFormKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _bloc.add(JoinByCodeSubmitted(_codeController.text));
  }

  void _popWithResultIfReady(JoinCourseResult? result) {
    if (!mounted || _hasPoppedSheet || _isPromptDialogOpen || result == null) {
      return;
    }
    _hasPoppedSheet = true;
    Navigator.of(context).pop(result);
  }

  Future<void> _openPromptDialog(Future<void> Function() openFn) async {
    if (_isPromptDialogOpen) return;
    _isPromptDialogOpen = true;
    await openFn();
    _isPromptDialogOpen = false;
    _popWithResultIfReady(_bloc.state.completedResult);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocProvider<JoinCourseBloc>.value(
      value: _bloc,
      child: BlocConsumer<JoinCourseBloc, JoinCourseState>(
        listener: (context, state) {
          if (state.completedResult != null) {
            _popWithResultIfReady(state.completedResult);
            return;
          }

          if (state.actionError != null && state.actionError!.isNotEmpty) {
            SnackBarUtils.showError(context, state.actionError!);
            _bloc.add(const JoinFeedbackCleared());
          }
        },
        listenWhen: (prev, curr) {
          if (prev.completedResult != curr.completedResult &&
              curr.completedResult != null) {
            return true;
          }
          if (prev.actionTimestamp != curr.actionTimestamp &&
              curr.actionError != null) {
            return true;
          }
          return false;
        },
        builder: (context, state) {
          return BlocListener<JoinCourseBloc, JoinCourseState>(
            listenWhen: (prev, curr) =>
                (prev.pendingStudentIdInput == null &&
                    curr.pendingStudentIdInput != null) ||
                (prev.pendingEntryCodeCourse == null &&
                    curr.pendingEntryCodeCourse != null),
            listener: (context, promptState) {
              if (promptState.pendingStudentIdInput != null) {
                _openPromptDialog(
                  () => showStudentIdPromptDialog(context, bloc: _bloc),
                );
              } else if (promptState.pendingEntryCodeCourse != null) {
                _openPromptDialog(
                  () => showEntryCodePromptDialog(context, bloc: _bloc),
                );
              }
            },
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Form(
                    key: _codeFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.joinByCodeLabel,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextField(
                                key: const Key('join_by_code_field'),
                                controller: _codeController,
                                hintText: l10n.joinByCodeHint,
                                textInputAction: TextInputAction.done,
                                textStyle: theme.textTheme.bodyLarge?.copyWith(
                                  fontFamily: 'JetBrainsMono',
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                ),
                                errorText: state.joinByCodeError,
                                validator: (val) {
                                  final trimmed = (val ?? '').trim();
                                  if (trimmed.isEmpty) {
                                    return l10n.validationJoinCodeRequired;
                                  }
                                  if (trimmed.length >
                                      CourseUiHelper.maxGeneratedCodeLength) {
                                    return l10n.validationJoinCodeMax;
                                  }
                                  return null;
                                },
                                onSubmitted: (_) => _submitJoinByCode(),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            AppActionButton(
                              key: const Key('join_by_code_submit_button'),
                              label: l10n.joinButtonAction,
                              loadingLabel: l10n.joiningAction,
                              isLoading: state.isJoiningByCode,
                              isFullWidth: false,
                              height: 52,
                              onPressed: state.isJoiningByCode
                                  ? null
                                  : _submitJoinByCode,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Text(
                          l10n.browsePublicCoursesDivider,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppSearchBar(
                    key: const Key('join_public_catalog_search_bar'),
                    hintText: l10n.publicCatalogSearchHint,
                    onSearch: (q) =>
                        _bloc.add(JoinPublicCatalogSearchChanged(q)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PublicCourseCatalogSection(
                    state: state,
                    onRetry: () =>
                        _bloc.add(const JoinPublicCatalogLoadRequested()),
                    onJoinCourse: (course) =>
                        _bloc.add(JoinPublicCourseRequested(course)),
                    onLoadMore: () =>
                        _bloc.add(const JoinPublicCatalogLoadMoreRequested()),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
