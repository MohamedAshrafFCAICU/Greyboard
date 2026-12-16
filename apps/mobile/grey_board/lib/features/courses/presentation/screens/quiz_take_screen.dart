import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/window_security_service.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../bloc/quiz_take_bloc.dart';
import '../bloc/quiz_take_event.dart';
import '../bloc/quiz_take_state.dart';
import '../utils/quiz_ui_helper.dart';
import '../widgets/components/quiz_take_desktop_layout.dart';
import '../widgets/components/quiz_take_mobile_layout.dart';
import '../widgets/components/quiz_take_tablet_layout.dart';

/// Full-screen timed student quiz runner & video-only proctoring route.
class QuizTakeScreen extends StatefulWidget {
  final String courseId;
  final String quizId;
  final CourseDetail? initialCourse;
  final CourseQuiz? initialQuiz;
  final QuizTakeBloc? bloc;
  final WindowSecurityService? windowSecurityService;
  final MediaUrlResolver? mediaUrlResolver;

  const QuizTakeScreen({
    super.key,
    required this.courseId,
    required this.quizId,
    this.initialCourse,
    this.initialQuiz,
    this.bloc,
    this.windowSecurityService,
    this.mediaUrlResolver,
  });

  @override
  State<QuizTakeScreen> createState() => _QuizTakeScreenState();
}

class _QuizTakeScreenState extends State<QuizTakeScreen> {
  late final QuizTakeBloc _bloc;
  late final bool _ownsBloc;
  late final WindowSecurityService? _windowSecurity;
  late final MediaUrlResolver _mediaUrlResolver;
  String get _securityToken => 'quiz_take:${widget.quizId}';

  @override
  void initState() {
    super.initState();
    _ownsBloc = widget.bloc == null;
    _bloc =
        widget.bloc ??
        sl<QuizTakeBloc>(
          param1: QuizTakeBlocParams(
            courseId: widget.courseId,
            quizId: widget.quizId,
          ),
        );
    _windowSecurity =
        widget.windowSecurityService ??
        (sl.isRegistered<WindowSecurityService>()
            ? sl<WindowSecurityService>()
            : null);
    _mediaUrlResolver =
        widget.mediaUrlResolver ??
        (sl.isRegistered<MediaUrlResolver>()
            ? sl<MediaUrlResolver>()
            : const MediaUrlResolver());

    unawaited(_windowSecurity?.acquireSecureScreen(_securityToken));
    _bloc.add(
      QuizTakeStarted(
        initialCourse: widget.initialCourse,
        initialQuiz: widget.initialQuiz,
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_windowSecurity?.releaseSecureScreen(_securityToken));
    if (_ownsBloc) {
      unawaited(_bloc.close());
    }
    super.dispose();
  }

  void _exitToClasswork() {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      context.go(
        AppRouter.courseDetailLocation(
          widget.courseId,
          tab: CourseWorkspaceTab.classwork,
        ),
      );
    }
  }

  Future<void> _handleExitAttempt(QuizTakeState state) async {
    if (state.status == QuizTakeStatus.proctoringPreparing ||
        state.status == QuizTakeStatus.submitting) {
      return;
    }
    if (state.status != QuizTakeStatus.active) {
      await _bloc.recorder.discardAndDeleteTempFile();
      if (mounted) _exitToClasswork();
      return;
    }

    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.classworkQuizLeaveConfirmTitle,
      message: l10n.classworkQuizLeaveConfirmMessage,
      confirmLabel: l10n.classworkQuizLeaveConfirmAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.statusWarning,
    );
    if (!confirmed || !mounted) return;
    await _bloc.recorder.discardAndDeleteTempFile();
    if (mounted) _exitToClasswork();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<QuizTakeBloc, QuizTakeState>(
      bloc: _bloc,
      listenWhen: (prev, curr) =>
          prev.noticeTimestamp != curr.noticeTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.accessRevoked) {
          context.go(AppRouter.coursesPath);
          return;
        }
        final code = state.inlineNoticeCode;
        if (code != null && code.isNotEmpty) {
          final msg = code == 'ANSWER_REQUIRED'
              ? l10n.classworkQuizAnswerRequiredToast
              : QuizUiHelper.resolveError(code, state.errorMessage, l10n);
          SnackBarUtils.showError(context, msg);
          _bloc.add(const QuizTakeFeedbackCleared());
        }
      },
      builder: (context, state) {
        final canPop =
            state.status != QuizTakeStatus.active &&
            state.status != QuizTakeStatus.proctoringPreparing &&
            state.status != QuizTakeStatus.submitting;
        final title = state.summary?.title ?? l10n.classworkQuizzesSegment;

        return PopScope(
          canPop: canPop,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              unawaited(_handleExitAttempt(state));
            }
          },
          child: FeatureSubScreenShell(
            title: title,
            titleIcon: AppIcons.quiz,
            isStandalone: true,
            enableScroll: false,
            showUtilityActions: false,
            onBack: () => unawaited(_handleExitAttempt(state)),
            body: AdaptiveLayoutManager(
              mobileLayout: (_) => QuizTakeMobileLayout(
                state: state,
                recorder: _bloc.recorder,
                mediaUrlResolver: _mediaUrlResolver,
                onCancelConsent: _exitToClasswork,
                onAcceptConsent: () =>
                    _bloc.add(const QuizTakeConsentAccepted()),
                onExit: _exitToClasswork,
                onSelectMcq: (qId, opt) => _bloc.add(
                  QuizTakeMcqAnswerSelected(questionId: qId, optionIndex: opt),
                ),
                onChangeWritten: (qId, txt) => _bloc.add(
                  QuizTakeWrittenAnswerChanged(questionId: qId, text: txt),
                ),
                onSubmit: () => _bloc.add(const QuizTakeSubmitRequested()),
              ),
              tabletLayout: (_) => QuizTakeTabletLayout(
                state: state,
                recorder: _bloc.recorder,
                mediaUrlResolver: _mediaUrlResolver,
                onCancelConsent: _exitToClasswork,
                onAcceptConsent: () =>
                    _bloc.add(const QuizTakeConsentAccepted()),
                onExit: _exitToClasswork,
                onSelectMcq: (qId, opt) => _bloc.add(
                  QuizTakeMcqAnswerSelected(questionId: qId, optionIndex: opt),
                ),
                onChangeWritten: (qId, txt) => _bloc.add(
                  QuizTakeWrittenAnswerChanged(questionId: qId, text: txt),
                ),
                onSubmit: () => _bloc.add(const QuizTakeSubmitRequested()),
              ),
              desktopLayout: (_) => QuizTakeDesktopLayout(
                state: state,
                recorder: _bloc.recorder,
                mediaUrlResolver: _mediaUrlResolver,
                onCancelConsent: _exitToClasswork,
                onAcceptConsent: () =>
                    _bloc.add(const QuizTakeConsentAccepted()),
                onExit: _exitToClasswork,
                onSelectMcq: (qId, opt) => _bloc.add(
                  QuizTakeMcqAnswerSelected(questionId: qId, optionIndex: opt),
                ),
                onChangeWritten: (qId, txt) => _bloc.add(
                  QuizTakeWrittenAnswerChanged(questionId: qId, text: txt),
                ),
                onSubmit: () => _bloc.add(const QuizTakeSubmitRequested()),
              ),
            ),
          ),
        );
      },
    );
  }
}
