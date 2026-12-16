import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/repositories/i_course_quizzes_repository.dart';
import '../../domain/usecases/create_quiz_usecase.dart';
import '../../domain/usecases/delete_quiz_usecase.dart';
import '../../domain/usecases/get_course_quizzes_usecase.dart';
import '../../domain/usecases/get_quiz_detail_usecase.dart';
import '../../domain/usecases/update_quiz_usecase.dart';
import 'course_quizzes_event.dart';
import 'course_quizzes_state.dart';

class CourseQuizzesBlocParams {
  final String courseId;

  const CourseQuizzesBlocParams({required this.courseId});
}

class CourseQuizzesBloc extends Bloc<CourseQuizzesEvent, CourseQuizzesState> {
  final String courseId;
  final ICourseQuizzesRepository repository;
  final GetCourseQuizzesUseCase getQuizzesUseCase;
  final GetQuizDetailUseCase getQuizDetailUseCase;
  final CreateQuizUseCase createQuizUseCase;
  final UpdateQuizUseCase updateQuizUseCase;
  final DeleteQuizUseCase deleteQuizUseCase;

  int _loadSeq = 0;
  StreamSubscription<CourseQuizzesCacheUpdate>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  CourseQuizzesBloc({
    required this.courseId,
    required this.repository,
    required this.getQuizzesUseCase,
    required this.getQuizDetailUseCase,
    required this.createQuizUseCase,
    required this.updateQuizUseCase,
    required this.deleteQuizUseCase,
  }) : super(_seedInitialState(repository: repository, courseId: courseId)) {
    on<CourseQuizzesLoadRequested>(_onLoadRequested);
    on<CourseQuizExpansionToggled>(_onExpansionToggled);
    on<CourseQuizPrepareEditRequested>(_onPrepareEditRequested);
    on<CourseQuizEditPromptConsumed>(_onEditPromptConsumed);
    on<CourseQuizBackgroundDetailArrived>(_onBackgroundDetailArrived);
    on<CourseQuizReviewRequested>(_onReviewRequested);
    on<CourseQuizReviewConsumed>(_onReviewConsumed);
    on<CourseQuizCreateRequested>(_onCreateRequested);
    on<CourseQuizUpdateRequested>(_onUpdateRequested);
    on<CourseQuizDeleteRequested>(_onDeleteRequested);
    on<CourseQuizzesUpdatedFromStream>(_onUpdatedFromStream);
    on<CourseQuizzesCourseRemovedFromStream>(_onCourseRemovedFromStream);
    on<CourseQuizzesFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.quizzesUpdates.listen((update) {
      if (update.courseId == courseId.trim()) {
        add(CourseQuizzesUpdatedFromStream(update));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim()) {
        add(const CourseQuizzesCourseRemovedFromStream());
      }
    });
  }

  static CourseQuizzesState _seedInitialState({
    required ICourseQuizzesRepository repository,
    required String courseId,
  }) {
    final snapshot = repository.getCachedQuizzesSync(courseId);
    if (snapshot != null) {
      return CourseQuizzesState(
        status: CourseQuizzesStatus.loaded,
        quizzes: snapshot.quizzes,
      );
    }
    return const CourseQuizzesState();
  }

  Future<void> _onLoadRequested(
    CourseQuizzesLoadRequested event,
    Emitter<CourseQuizzesState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasVisible = state.hasVisibleContent;
    emit(
      state.copyWith(
        status: hasVisible ? state.status : CourseQuizzesStatus.loading,
        isRefreshing: hasVisible,
        actionError: const FieldUpdate<String?>(null),
        actionErrorCode: const FieldUpdate<String?>(null),
      ),
    );

    final result = await getQuizzesUseCase(
      courseId,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              isRefreshing: false,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        if (hasVisible) {
          if (failure.isPassiveConnectivityFailure) {
            emit(state.copyWith(isRefreshing: false));
          } else {
            emit(
              state.copyWith(
                isRefreshing: false,
                actionError: FieldUpdate<String?>(failure.message),
                actionErrorCode: FieldUpdate<String?>(_errorCodeOf(failure)),
                actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
              ),
            );
          }
          return;
        }
        emit(
          state.copyWith(
            status: CourseQuizzesStatus.error,
            isRefreshing: false,
            actionError: FieldUpdate<String?>(failure.message),
            actionErrorCode: FieldUpdate<String?>(_errorCodeOf(failure)),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (quizzes) {
        emit(
          state.copyWith(
            status: CourseQuizzesStatus.loaded,
            quizzes: quizzes,
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onExpansionToggled(
    CourseQuizExpansionToggled event,
    Emitter<CourseQuizzesState> emit,
  ) {
    final nextExpanded = Set<String>.of(state.expandedIds);
    if (nextExpanded.contains(event.quizId)) {
      nextExpanded.remove(event.quizId);
    } else {
      nextExpanded.add(event.quizId);
    }
    emit(state.copyWith(expandedIds: Set<String>.unmodifiable(nextExpanded)));
  }

  Future<void> _onPrepareEditRequested(
    CourseQuizPrepareEditRequested event,
    Emitter<CourseQuizzesState> emit,
  ) async {
    final id = event.quizId;
    if (state.busyQuizIds.contains(id)) return;

    final cached = repository.getCachedQuizDetailSync(courseId, id);
    if (cached != null) {
      emit(
        state.copyWith(
          readyToEditQuiz: FieldUpdate<QuizDetail?>(cached),
          editTriggerTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          refreshedQuizDetail: const FieldUpdate<QuizDetail?>(null),
          refreshedTriggerTimestamp: const FieldUpdate<DateTime?>(null),
        ),
      );
      unawaited(_refreshEditDetailInBackground(id));
      return;
    }

    final nextBusy = Set<String>.of(state.busyQuizIds)..add(id);
    emit(state.copyWith(busyQuizIds: nextBusy));

    final result = await getQuizDetailUseCase(
      courseId,
      id,
      forceRefresh: true,
      useRamCache: true,
    );
    final clearedBusy = Set<String>.of(state.busyQuizIds)..remove(id);

    result.fold(
      (failure) {
        emit(state.copyWith(busyQuizIds: clearedBusy));
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        } else {
          emit(
            state.copyWith(
              actionError: FieldUpdate<String?>(failure.message),
              actionErrorCode: FieldUpdate<String?>(_errorCodeOf(failure)),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        }
      },
      (detail) {
        emit(
          state.copyWith(
            busyQuizIds: clearedBusy,
            readyToEditQuiz: FieldUpdate<QuizDetail?>(detail),
            editTriggerTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            refreshedQuizDetail: const FieldUpdate<QuizDetail?>(null),
            refreshedTriggerTimestamp: const FieldUpdate<DateTime?>(null),
          ),
        );
      },
    );
  }

  Future<void> _refreshEditDetailInBackground(String quizId) async {
    final result = await getQuizDetailUseCase(
      courseId,
      quizId,
      forceRefresh: true,
      useRamCache: true,
    );
    if (isClosed) return;
    result.fold((_) {}, (detail) {
      if (!isClosed) {
        add(CourseQuizBackgroundDetailArrived(detail));
      }
    });
  }

  void _onBackgroundDetailArrived(
    CourseQuizBackgroundDetailArrived event,
    Emitter<CourseQuizzesState> emit,
  ) {
    emit(
      state.copyWith(
        refreshedQuizDetail: FieldUpdate<QuizDetail?>(event.detail),
        refreshedTriggerTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onEditPromptConsumed(
    CourseQuizEditPromptConsumed event,
    Emitter<CourseQuizzesState> emit,
  ) {
    emit(
      state.copyWith(
        readyToEditQuiz: const FieldUpdate<QuizDetail?>(null),
        editTriggerTimestamp: const FieldUpdate<DateTime?>(null),
      ),
    );
  }

  Future<void> _onReviewRequested(
    CourseQuizReviewRequested event,
    Emitter<CourseQuizzesState> emit,
  ) async {
    final id = event.quizId;
    if (state.busyQuizIds.contains(id)) return;
    final nextBusy = Set<String>.of(state.busyQuizIds)..add(id);
    emit(state.copyWith(busyQuizIds: nextBusy, answersNotEnabledNotice: false));

    final result = await getQuizDetailUseCase(
      courseId,
      id,
      forceRefresh: true,
      useRamCache: false,
    );
    final clearedBusy = Set<String>.of(state.busyQuizIds)..remove(id);

    result.fold(
      (failure) {
        emit(state.copyWith(busyQuizIds: clearedBusy));
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        } else {
          emit(
            state.copyWith(
              actionError: FieldUpdate<String?>(failure.message),
              actionErrorCode: FieldUpdate<String?>(_errorCodeOf(failure)),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        }
      },
      (detail) {
        if (!detail.showCorrectAnswers) {
          emit(
            state.copyWith(
              busyQuizIds: clearedBusy,
              answersNotEnabledNotice: true,
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            busyQuizIds: clearedBusy,
            reviewQuizDetail: FieldUpdate<QuizDetail?>(detail),
            reviewTriggerTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _onReviewConsumed(
    CourseQuizReviewConsumed event,
    Emitter<CourseQuizzesState> emit,
  ) {
    emit(
      state.copyWith(
        reviewQuizDetail: const FieldUpdate<QuizDetail?>(null),
        reviewTriggerTimestamp: const FieldUpdate<DateTime?>(null),
      ),
    );
  }

  Future<void> _onCreateRequested(
    CourseQuizCreateRequested event,
    Emitter<CourseQuizzesState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isSubmitting: true));
    final result = await createQuizUseCase(event.input);
    result.fold((failure) => _emitSubmissionFailure(emit, failure), (_) {
      emit(
        state.copyWith(
          status: CourseQuizzesStatus.loaded,
          isSubmitting: false,
          editorSuccess: true,
          lastMutation: const FieldUpdate<CourseQuizMutationKind?>(
            CourseQuizMutationKind.created,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  Future<void> _onUpdateRequested(
    CourseQuizUpdateRequested event,
    Emitter<CourseQuizzesState> emit,
  ) async {
    emit(state.clearedFeedback().copyWith(isSubmitting: true));
    final result = await updateQuizUseCase(event.input);
    result.fold((failure) => _emitSubmissionFailure(emit, failure), (_) {
      emit(
        state.copyWith(
          isSubmitting: false,
          editorSuccess: true,
          lastMutation: const FieldUpdate<CourseQuizMutationKind?>(
            CourseQuizMutationKind.updated,
          ),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  Future<void> _onDeleteRequested(
    CourseQuizDeleteRequested event,
    Emitter<CourseQuizzesState> emit,
  ) async {
    final id = event.quizId;
    final nextBusy = Set<String>.of(state.busyQuizIds)..add(id);
    emit(state.copyWith(busyQuizIds: nextBusy));

    final result = await deleteQuizUseCase(courseId, id);
    final clearedBusy = Set<String>.of(state.busyQuizIds)..remove(id);

    result.fold(
      (failure) {
        emit(state.copyWith(busyQuizIds: clearedBusy));
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        } else {
          emit(
            state.copyWith(
              actionError: FieldUpdate<String?>(failure.message),
              actionErrorCode: FieldUpdate<String?>(_errorCodeOf(failure)),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        }
      },
      (_) {
        emit(
          state.copyWith(
            busyQuizIds: clearedBusy,
            expandedIds: Set<String>.of(state.expandedIds)..remove(id),
            lastMutation: const FieldUpdate<CourseQuizMutationKind?>(
              CourseQuizMutationKind.deleted,
            ),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _emitSubmissionFailure(
    Emitter<CourseQuizzesState> emit,
    Failure failure,
  ) {
    if (failure is CourseAccessRevokedFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          accessRevoked: true,
          actionError: FieldUpdate<String?>(failure.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    if (failure is MediaInputFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          editorMediaErrorCode: FieldUpdate<MediaInputErrorCode?>(failure.code),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    if (failure is ValidationFailure) {
      emit(
        state.copyWith(
          isSubmitting: false,
          editorFieldErrors: failure.fieldErrors ?? const {},
          actionError: FieldUpdate<String?>(failure.message),
          actionErrorCode: const FieldUpdate<String?>(null),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        isSubmitting: false,
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(_errorCodeOf(failure)),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  String? _errorCodeOf(Failure failure) =>
      failure is ServerFailure ? failure.errorCode : null;

  void _onUpdatedFromStream(
    CourseQuizzesUpdatedFromStream event,
    Emitter<CourseQuizzesState> emit,
  ) {
    emit(
      state.copyWith(
        status: CourseQuizzesStatus.loaded,
        quizzes: event.update.quizzes,
      ),
    );
  }

  void _onCourseRemovedFromStream(
    CourseQuizzesCourseRemovedFromStream event,
    Emitter<CourseQuizzesState> emit,
  ) {
    emit(
      state.copyWith(
        accessRevoked: true,
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onFeedbackCleared(
    CourseQuizzesFeedbackCleared event,
    Emitter<CourseQuizzesState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
