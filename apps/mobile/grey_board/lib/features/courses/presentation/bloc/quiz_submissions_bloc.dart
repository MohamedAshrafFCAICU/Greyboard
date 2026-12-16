import 'dart:async';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../data/datasources/course_quizzes_remote_data_source.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/quiz_grading_inputs.dart';
import '../../domain/entities/quiz_submission.dart';
import '../../domain/repositories/i_course_quizzes_repository.dart';
import '../../domain/repositories/i_course_repository.dart';
import '../../domain/usecases/get_course_detail_usecase.dart';
import '../../domain/usecases/get_quiz_detail_usecase.dart';
import '../../domain/usecases/quiz_submissions_usecases.dart';
import 'quiz_submissions_event.dart';
import 'quiz_submissions_state.dart';

part 'quiz_submissions_bloc_handlers.dart';
part 'quiz_submissions_proctoring_handlers.dart';

class QuizSubmissionsBlocParams {
  final String courseId;
  final String quizId;
  final CourseDetail? initialCourse;
  final CourseQuiz? initialQuiz;

  const QuizSubmissionsBlocParams({
    required this.courseId,
    required this.quizId,
    this.initialCourse,
    this.initialQuiz,
  });
}

class QuizSubmissionsBloc
    extends Bloc<QuizSubmissionsEvent, QuizSubmissionsState> {
  final String courseId;
  final String quizId;
  final ICourseRepository courseRepository;
  final ICourseQuizzesRepository quizzesRepository;
  final GetCourseDetailUseCase getCourseDetailUseCase;
  final GetQuizDetailUseCase getQuizDetailUseCase;
  final GetQuizSubmissionsUseCase getQuizSubmissionsUseCase;
  final GetQuizSubmissionDetailUseCase getQuizSubmissionDetailUseCase;
  final GradeQuizQuestionAnswerUseCase gradeQuestionAnswerUseCase;
  final GradeQuizSubmissionUseCase gradeQuizSubmissionUseCase;
  final PublishQuizGradesUseCase publishQuizGradesUseCase;
  final GetCheatingDetectionReportUseCase getCheatingDetectionReportUseCase;
  final GetViolationCapturesUseCase getViolationCapturesUseCase;
  final GetViolationCaptureBytesUseCase getViolationCaptureBytesUseCase;

  int _loadSeq = 0;
  int _reportSeq = 0;
  StreamSubscription<CourseQuizzesCacheUpdate>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  QuizSubmissionsBloc({
    required this.courseId,
    required this.quizId,
    required this.courseRepository,
    required this.quizzesRepository,
    required this.getCourseDetailUseCase,
    required this.getQuizDetailUseCase,
    required this.getQuizSubmissionsUseCase,
    required this.getQuizSubmissionDetailUseCase,
    required this.gradeQuestionAnswerUseCase,
    required this.gradeQuizSubmissionUseCase,
    required this.publishQuizGradesUseCase,
    required this.getCheatingDetectionReportUseCase,
    required this.getViolationCapturesUseCase,
    required this.getViolationCaptureBytesUseCase,
    CourseDetail? initialCourse,
    CourseQuiz? initialQuiz,
  }) : super(
         _seedInitialState(
           courseId: courseId,
           quizId: quizId,
           courseRepository: courseRepository,
           quizzesRepository: quizzesRepository,
           initialCourse: initialCourse,
           initialQuiz: initialQuiz,
         ),
       ) {
    on<QuizSubmissionsStarted>(_onStarted);
    on<QuizSubmissionsSearchChanged>(_onSearchChanged);
    on<QuizSubmissionsFilterChanged>(_onFilterChanged);
    on<QuizSubmissionDetailRequested>(_handleDetailRequested);
    on<QuizSubmissionDetailCleared>(_onDetailCleared);
    on<QuizAnswerGradeSubmitted>(_handleAnswerGradeSubmitted);
    on<QuizOverallGradeSubmitted>(_handleOverallGradeSubmitted);
    on<QuizGradesPublishRequested>(_handlePublishRequested);
    on<QuizCheatingReportRequested>(_handleCheatingReportRequested);
    on<QuizCheatingReportCleared>(_onReportCleared);
    on<QuizSubmissionsSyncedFromStream>(_onSyncedFromStream);
    on<QuizSubmissionsCourseRemovedFromStream>(_onCourseRemoved);
    on<QuizSubmissionsFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = quizzesRepository.quizzesUpdates.listen((update) {
      if (update.courseId == courseId.trim()) {
        final match = update.quizzes.firstWhereOrNull(
          (q) => q.id == quizId.trim(),
        );
        add(QuizSubmissionsSyncedFromStream(match));
      }
    });
    _removedSub = quizzesRepository.courseRemovedEvents.listen((id) {
      if (id == courseId.trim()) {
        add(const QuizSubmissionsCourseRemovedFromStream());
      }
    });
  }

  static QuizSubmissionsState _seedInitialState({
    required String courseId,
    required String quizId,
    required ICourseRepository courseRepository,
    required ICourseQuizzesRepository quizzesRepository,
    CourseDetail? initialCourse,
    CourseQuiz? initialQuiz,
  }) {
    final cId = courseId.trim();
    final qId = quizId.trim();
    final cachedCourse =
        initialCourse ?? courseRepository.getCachedCourseDetailSync(cId);
    final cachedQuiz =
        initialQuiz ??
        quizzesRepository
            .getCachedQuizzesSync(cId)
            ?.quizzes
            .firstWhereOrNull((q) => q.id == qId);
    final cachedSubs = quizzesRepository.getCachedQuizSubmissionsSync(cId, qId);
    return QuizSubmissionsState(
      status: cachedSubs != null
          ? QuizSubmissionsStatus.loaded
          : QuizSubmissionsStatus.initial,
      course: cachedCourse,
      quiz: cachedQuiz,
      submissions: cachedSubs ?? const <QuizSubmissionListItem>[],
    );
  }

  Future<void> _onStarted(
    QuizSubmissionsStarted event,
    Emitter<QuizSubmissionsState> emit,
  ) async {
    final cachedCourse = state.course;
    if (cachedCourse != null && !cachedCourse.isInstructorOrCreator) {
      emit(
        state.copyWith(
          nonInstructorForbidden: true,
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }

    final seq = ++_loadSeq;
    final hasLoaded = state.hasLoadedList;
    if (hasLoaded) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(
        state.clearedFeedback().copyWith(status: QuizSubmissionsStatus.loading),
      );
    }

    final courseFuture = cachedCourse == null
        ? getCourseDetailUseCase(courseId)
        : Future.value(null);
    final quizFuture = (state.quiz == null || event.forceRefresh)
        ? getQuizDetailUseCase(
            courseId,
            quizId,
            forceRefresh: event.forceRefresh,
          )
        : Future.value(null);
    final submissionsFuture = getQuizSubmissionsUseCase(
      courseId,
      quizId,
      forceRefresh: event.forceRefresh,
    );

    final courseRes = await courseFuture;
    final quizRes = await quizFuture;
    final submissionsRes = await submissionsFuture;
    if (seq != _loadSeq) return;

    var nextCourse = state.course;
    if (courseRes != null) {
      final failed = courseRes.fold((f) => f, (c) {
        nextCourse = c;
        return null;
      });
      if (failed is CourseAccessRevokedFailure) {
        _emitRevoked(emit, failed.message);
        return;
      }
    }

    if (nextCourse != null && !nextCourse!.isInstructorOrCreator) {
      emit(
        state.copyWith(
          isRefreshing: false,
          course: FieldUpdate<CourseDetail?>(nextCourse),
          nonInstructorForbidden: true,
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }

    var nextQuiz = state.quiz;
    quizRes?.fold((_) {}, (detail) {
      final wasPublished = nextQuiz?.isPublished ?? false;
      nextQuiz = detail.summary.copyWith(
        isPublished: detail.summary.isPublished || wasPublished,
      );
    });

    submissionsRes.fold(
      (failure) {
        emit(
          state.copyWith(
            course: FieldUpdate<CourseDetail?>(nextCourse),
            quiz: FieldUpdate<CourseQuiz?>(nextQuiz),
            isRefreshing: false,
            status: hasLoaded
                ? QuizSubmissionsStatus.loaded
                : QuizSubmissionsStatus.error,
          ),
        );
        _handleActionFailure(emit, failure);
      },
      (items) {
        final sorted = List<QuizSubmissionListItem>.of(
          items,
        )..sort((a, b) => b.submissionDateTime.compareTo(a.submissionDateTime));
        emit(
          state.copyWith(
            status: QuizSubmissionsStatus.loaded,
            course: FieldUpdate<CourseDetail?>(nextCourse),
            quiz: FieldUpdate<CourseQuiz?>(nextQuiz),
            submissions: List<QuizSubmissionListItem>.unmodifiable(sorted),
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onSearchChanged(
    QuizSubmissionsSearchChanged event,
    Emitter<QuizSubmissionsState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(
    QuizSubmissionsFilterChanged event,
    Emitter<QuizSubmissionsState> emit,
  ) {
    if (state.filter == event.filter) return;
    emit(state.copyWith(filter: event.filter));
  }

  void _onDetailCleared(
    QuizSubmissionDetailCleared event,
    Emitter<QuizSubmissionsState> emit,
  ) {
    emit(
      state.copyWith(
        isLoadingDetail: false,
        selectedDetail: const FieldUpdate<QuizSubmissionDetail?>(null),
        detailError: const FieldUpdate<String?>(null),
        savingAnswerIds: const <String>{},
        isSavingOverallGrade: false,
      ),
    );
  }

  void _onReportCleared(
    QuizCheatingReportCleared event,
    Emitter<QuizSubmissionsState> emit,
  ) {
    ++_reportSeq;
    emit(
      state.copyWith(
        isLoadingReport: false,
        reportNotReady: false,
        cheatingReport: const FieldUpdate<CheatingDetectionReport?>(null),
        reportError: const FieldUpdate<String?>(null),
        violationCaptures: const <ViolationCaptureItem>[],
        isLoadingCaptures: false,
        captureBytesByFileName: const <String, Uint8List>{},
        loadingCaptureFiles: const <String>{},
        failedCaptureFiles: const <String>{},
      ),
    );
  }

  void _onSyncedFromStream(
    QuizSubmissionsSyncedFromStream event,
    Emitter<QuizSubmissionsState> emit,
  ) {
    if (event.updatedQuiz != null) {
      emit(state.copyWith(quiz: FieldUpdate<CourseQuiz?>(event.updatedQuiz)));
    }
  }

  void _onCourseRemoved(
    QuizSubmissionsCourseRemovedFromStream event,
    Emitter<QuizSubmissionsState> emit,
  ) {
    _emitRevoked(emit, '');
  }

  void _onFeedbackCleared(
    QuizSubmissionsFeedbackCleared event,
    Emitter<QuizSubmissionsState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    quizzesRepository.clearProctoringSessionCaches(courseId, quizId);
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
