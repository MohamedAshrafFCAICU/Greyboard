import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/services/app_lifecycle_notifier.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/course_quiz_inputs.dart';
import '../../domain/repositories/i_course_quizzes_repository.dart';
import '../../domain/repositories/i_course_repository.dart';
import '../../domain/usecases/get_course_detail_usecase.dart';
import '../../domain/usecases/get_course_quizzes_usecase.dart';
import '../../domain/usecases/get_quiz_detail_usecase.dart';
import '../../domain/usecases/submit_quiz_usecase.dart';
import '../utils/quiz_proctoring_recorder.dart';
import 'quiz_take_event.dart';
import 'quiz_take_state.dart';

class QuizTakeBlocParams {
  final String courseId;
  final String quizId;
  final IQuizProctoringRecorder? recorderOverride;
  final DateTime Function()? nowUtcOverride;

  const QuizTakeBlocParams({
    required this.courseId,
    required this.quizId,
    this.recorderOverride,
    this.nowUtcOverride,
  });
}

/// Strictly Tier-1 RAM-only BLoC governing student quiz taking, wall-clock
/// countdown + 60s grace window, video-only proctoring lifecycle, and cleanup.
class QuizTakeBloc extends Bloc<QuizTakeEvent, QuizTakeState> {
  final String courseId;
  final String quizId;
  final ICourseRepository courseRepository;
  final ICourseQuizzesRepository quizzesRepository;
  final GetCourseDetailUseCase getCourseDetailUseCase;
  final GetCourseQuizzesUseCase getCourseQuizzesUseCase;
  final GetQuizDetailUseCase getQuizDetailUseCase;
  final SubmitQuizUseCase submitQuizUseCase;
  final IQuizProctoringRecorder recorder;
  final AppLifecycleNotifier? lifecycleNotifier;
  final DateTime Function() _nowUtc;

  Timer? _countdownTimer;
  bool _hasTerminatedOrSubmitted = false;

  QuizTakeBloc({
    required this.courseId,
    required this.quizId,
    required this.courseRepository,
    required this.quizzesRepository,
    required this.getCourseDetailUseCase,
    required this.getCourseQuizzesUseCase,
    required this.getQuizDetailUseCase,
    required this.submitQuizUseCase,
    required this.recorder,
    this.lifecycleNotifier,
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc()),
       super(const QuizTakeState()) {
    on<QuizTakeStarted>(_onStarted);
    on<QuizTakeConsentAccepted>(_onConsentAccepted);
    on<QuizTakeMcqAnswerSelected>(_onMcqSelected);
    on<QuizTakeWrittenAnswerChanged>(_onWrittenChanged);
    on<QuizTakeTimerTicked>(_onTimerTicked);
    on<QuizTakeSubmitRequested>(_onSubmitRequested);
    on<QuizTakeBackgroundDetected>(_onBackgroundDetected);
    on<QuizTakeFeedbackCleared>(_onFeedbackCleared);

    lifecycleNotifier?.stateNotifier.addListener(_handleAppLifecycleChange);
  }

  void _handleAppLifecycleChange() {
    if (isClosed || _hasTerminatedOrSubmitted) return;
    if (lifecycleNotifier?.isBackgrounded == true &&
        state.status == QuizTakeStatus.active &&
        state.enableCheatDetection) {
      add(const QuizTakeBackgroundDetected());
    }
  }

  Future<void> _onStarted(
    QuizTakeStarted event,
    Emitter<QuizTakeState> emit,
  ) async {
    var course =
        event.initialCourse ??
        courseRepository.getCachedCourseDetailSync(courseId);
    if (course == null) {
      final courseRes = await getCourseDetailUseCase(courseId);
      final failed = courseRes.fold((f) => f, (c) {
        course = c;
        return null;
      });
      if (failed != null) {
        _emitFailure(emit, failed);
        return;
      }
    }

    if (course != null &&
        (course!.isInstructorOrCreator || course!.isArchived)) {
      emit(
        state.copyWith(
          status: QuizTakeStatus.error,
          course: FieldUpdate<CourseDetail?>(course),
          errorCode: const FieldUpdate<String?>('QUIZ_NOT_AVAILABLE'),
        ),
      );
      return;
    }

    var summary =
        event.initialQuiz ??
        quizzesRepository
            .getCachedQuizzesSync(courseId)
            ?.quizzes
            .firstWhereOrNull((q) => q.id == quizId);

    if (summary == null) {
      final listRes = await getCourseQuizzesUseCase(courseId);
      final failed = listRes.fold((f) => f, (items) {
        summary = items.firstWhereOrNull((q) => q.id == quizId);
        return null;
      });
      if (failed != null) {
        _emitFailure(emit, failed);
        return;
      }
    }

    if (summary == null) {
      emit(
        state.copyWith(
          status: QuizTakeStatus.error,
          course: FieldUpdate<CourseDetail?>(course),
          errorCode: const FieldUpdate<String?>('QUIZ_DELETED'),
        ),
      );
      return;
    }

    if (summary!.isSubmittedByStudent) {
      emit(
        state.copyWith(
          status: QuizTakeStatus.error,
          course: FieldUpdate<CourseDetail?>(course),
          summary: FieldUpdate<CourseQuiz?>(summary),
          errorCode: const FieldUpdate<String?>('ALREADY_SUBMITTED'),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        course: FieldUpdate<CourseDetail?>(course),
        summary: FieldUpdate<CourseQuiz?>(summary),
      ),
    );

    if (summary!.enableCheatDetection) {
      emit(state.copyWith(status: QuizTakeStatus.consentRequired));
      return;
    }

    await _loadQuestionsAndActivate(emit, withProctoring: false);
  }

  Future<void> _onConsentAccepted(
    QuizTakeConsentAccepted event,
    Emitter<QuizTakeState> emit,
  ) async {
    if (state.status != QuizTakeStatus.consentRequired) return;
    emit(state.copyWith(status: QuizTakeStatus.proctoringPreparing));
    await _loadQuestionsAndActivate(emit, withProctoring: true);
  }

  Future<void> _loadQuestionsAndActivate(
    Emitter<QuizTakeState> emit, {
    required bool withProctoring,
  }) async {
    if (withProctoring) {
      try {
        await recorder.initializeFrontCamera();
        await recorder.startVideoOnlyRecording();
      } on QuizProctoringException catch (e) {
        await recorder.discardAndDeleteTempFile();
        emit(
          state.copyWith(
            status: QuizTakeStatus.error,
            isRecordingActive: false,
            recorderErrorKind: FieldUpdate<QuizRecorderErrorKind?>(e.kind),
            errorMessage: FieldUpdate<String?>(
              e.message.trim().isEmpty ? null : e.message.trim(),
            ),
          ),
        );
        return;
      } catch (e) {
        await recorder.discardAndDeleteTempFile();
        emit(
          state.copyWith(
            status: QuizTakeStatus.error,
            isRecordingActive: false,
            recorderErrorKind: const FieldUpdate<QuizRecorderErrorKind?>(
              QuizRecorderErrorKind.initializationFailed,
            ),
            errorMessage: FieldUpdate<String?>(e.toString()),
          ),
        );
        return;
      }
    }

    final detailRes = await getQuizDetailUseCase(
      courseId,
      quizId,
      forceRefresh: true,
      useRamCache: false,
    );

    await detailRes.fold(
      (failure) async {
        await recorder.discardAndDeleteTempFile();
        _emitFailure(emit, failure);
      },
      (detail) async {
        final now = _nowUtc();
        final scheduledEnd = detail.summary.endDateTime;
        final sessionEnd = now.add(
          Duration(minutes: detail.summary.durationMinutes),
        );
        final endAtUtc = sessionEnd.isBefore(scheduledEnd)
            ? sessionEnd
            : scheduledEnd;
        final graceDeadlineUtc = detail.summary.deadlineWithGrace;
        final remaining = endAtUtc.difference(now).inSeconds;
        final clampedRemaining = remaining > 0 ? remaining : 0;

        emit(
          state.copyWith(
            status: QuizTakeStatus.active,
            summary: FieldUpdate<CourseQuiz?>(detail.summary),
            detail: FieldUpdate<QuizDetail?>(detail),
            endAtUtc: FieldUpdate<DateTime?>(endAtUtc),
            graceDeadlineUtc: FieldUpdate<DateTime?>(graceDeadlineUtc),
            remainingSeconds: clampedRemaining,
            isRecordingActive: withProctoring && recorder.isRecording,
          ),
        );

        if (clampedRemaining <= 0) {
          add(const QuizTakeSubmitRequested(isAutoSubmit: true));
        } else {
          _startCountdownTimer();
        }
      },
    );
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) add(const QuizTakeTimerTicked());
    });
  }

  void _onMcqSelected(
    QuizTakeMcqAnswerSelected event,
    Emitter<QuizTakeState> emit,
  ) {
    if (state.status != QuizTakeStatus.active) return;
    final next = Map<String, int>.of(state.mcqAnswers)
      ..[event.questionId] = event.optionIndex;
    emit(state.copyWith(mcqAnswers: Map<String, int>.unmodifiable(next)));
  }

  void _onWrittenChanged(
    QuizTakeWrittenAnswerChanged event,
    Emitter<QuizTakeState> emit,
  ) {
    if (state.status != QuizTakeStatus.active) return;
    final next = Map<String, String>.of(state.writtenAnswers)
      ..[event.questionId] = event.text;
    emit(
      state.copyWith(writtenAnswers: Map<String, String>.unmodifiable(next)),
    );
  }

  void _onTimerTicked(QuizTakeTimerTicked event, Emitter<QuizTakeState> emit) {
    if (state.status != QuizTakeStatus.active || state.endAtUtc == null) {
      return;
    }
    final remaining = state.endAtUtc!.difference(_nowUtc()).inSeconds;
    if (remaining <= 0) {
      _countdownTimer?.cancel();
      emit(state.copyWith(remainingSeconds: 0));
      add(const QuizTakeSubmitRequested(isAutoSubmit: true));
      return;
    }
    if (remaining != state.remainingSeconds) {
      emit(state.copyWith(remainingSeconds: remaining));
    }
  }

  Future<void> _onSubmitRequested(
    QuizTakeSubmitRequested event,
    Emitter<QuizTakeState> emit,
  ) async {
    if (_hasTerminatedOrSubmitted) return;
    if (state.status != QuizTakeStatus.active && !event.isAutoSubmit) return;

    final answers = _buildAnsweredInputs();
    if (answers.isEmpty) {
      if (event.isAutoSubmit) {
        _hasTerminatedOrSubmitted = true;
        _countdownTimer?.cancel();
        await recorder.discardAndDeleteTempFile();
        emit(
          state.copyWith(
            status: QuizTakeStatus.timeExpiredEmpty,
            isRecordingActive: false,
            detail: const FieldUpdate<QuizDetail?>(null),
            mcqAnswers: const <String, int>{},
            writtenAnswers: const <String, String>{},
          ),
        );
      } else {
        emit(
          state.copyWith(
            inlineNoticeCode: const FieldUpdate<String?>('ANSWER_REQUIRED'),
            noticeTimestamp: FieldUpdate<DateTime?>(_nowUtc()),
          ),
        );
      }
      return;
    }

    _hasTerminatedOrSubmitted = true;
    _countdownTimer?.cancel();
    emit(
      state.copyWith(
        status: QuizTakeStatus.submitting,
        isAutoSubmitting: event.isAutoSubmit,
      ),
    );

    try {
      String? videoPath;
      if (state.enableCheatDetection) {
        videoPath = await recorder.stopAndGetVideoPath();
      }
      final result = await submitQuizUseCase(
        SubmitQuizInput(
          courseId: courseId,
          quizId: quizId,
          answers: answers,
          videoFilePath: videoPath,
        ),
      );
      result.fold(
        (failure) {
          _hasTerminatedOrSubmitted = false;
          _emitFailure(emit, failure, allowRetryIfActive: !event.isAutoSubmit);
        },
        (_) {
          emit(
            state.copyWith(
              status: QuizTakeStatus.submitted,
              wasAutoSubmitted: event.isAutoSubmit,
              isAutoSubmitting: false,
              isRecordingActive: false,
              detail: const FieldUpdate<QuizDetail?>(null),
              mcqAnswers: const <String, int>{},
              writtenAnswers: const <String, String>{},
            ),
          );
        },
      );
    } finally {
      await recorder.discardAndDeleteTempFile();
    }
  }

  Future<void> _onBackgroundDetected(
    QuizTakeBackgroundDetected event,
    Emitter<QuizTakeState> emit,
  ) async {
    if (_hasTerminatedOrSubmitted || state.status != QuizTakeStatus.active) {
      return;
    }
    _hasTerminatedOrSubmitted = true;
    _countdownTimer?.cancel();
    await recorder.discardAndDeleteTempFile();
    emit(
      state.copyWith(
        status: QuizTakeStatus.terminatedCheating,
        isRecordingActive: false,
        detail: const FieldUpdate<QuizDetail?>(null),
        mcqAnswers: const <String, int>{},
        writtenAnswers: const <String, String>{},
      ),
    );
  }

  void _onFeedbackCleared(
    QuizTakeFeedbackCleared event,
    Emitter<QuizTakeState> emit,
  ) {
    emit(
      state.copyWith(
        inlineNoticeCode: const FieldUpdate<String?>(null),
        noticeTimestamp: const FieldUpdate<DateTime?>(null),
      ),
    );
  }

  List<QuizAnswerInput> _buildAnsweredInputs() {
    final questions = state.detail?.questions ?? const <QuizQuestion>[];
    final items = <QuizAnswerInput>[];
    for (final q in questions) {
      if (q.questionType == QuizQuestionType.mcq) {
        final chosen = state.mcqAnswers[q.id];
        if (chosen != null) {
          items.add(
            QuizAnswerInput(questionId: q.id, chosenOptionIndex: chosen),
          );
        }
      } else {
        final raw = state.writtenAnswers[q.id]?.trim() ?? '';
        if (raw.isNotEmpty) {
          items.add(QuizAnswerInput(questionId: q.id, textAnswer: raw));
        }
      }
    }
    return List<QuizAnswerInput>.unmodifiable(items);
  }

  void _emitFailure(
    Emitter<QuizTakeState> emit,
    Failure failure, {
    bool allowRetryIfActive = false,
  }) {
    if (failure is CourseAccessRevokedFailure) {
      emit(
        state.copyWith(
          status: QuizTakeStatus.error,
          accessRevoked: true,
          isRecordingActive: false,
          detail: const FieldUpdate<QuizDetail?>(null),
          mcqAnswers: const <String, int>{},
          writtenAnswers: const <String, String>{},
          errorMessage: FieldUpdate<String?>(failure.message),
        ),
      );
      return;
    }

    final code = failure is ServerFailure ? failure.errorCode : null;
    if (allowRetryIfActive && state.detail != null) {
      emit(
        state.copyWith(
          status: QuizTakeStatus.active,
          isAutoSubmitting: false,
          isRecordingActive: false,
          inlineNoticeCode: FieldUpdate<String?>(code ?? 'SUBMIT_FAILED'),
          errorMessage: FieldUpdate<String?>(failure.message),
          noticeTimestamp: FieldUpdate<DateTime?>(_nowUtc()),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: QuizTakeStatus.error,
        isAutoSubmitting: false,
        isRecordingActive: false,
        detail: const FieldUpdate<QuizDetail?>(null),
        mcqAnswers: const <String, int>{},
        writtenAnswers: const <String, String>{},
        errorCode: FieldUpdate<String?>(code),
        errorMessage: FieldUpdate<String?>(failure.message),
      ),
    );
  }

  @override
  Future<void> close() async {
    lifecycleNotifier?.stateNotifier.removeListener(_handleAppLifecycleChange);
    _countdownTimer?.cancel();
    await recorder.dispose();
    return super.close();
  }
}
