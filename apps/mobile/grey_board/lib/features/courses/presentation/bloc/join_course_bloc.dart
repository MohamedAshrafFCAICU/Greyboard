import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/course_summary.dart';
import '../../domain/entities/join_course_result.dart';
import '../../domain/usecases/get_public_courses_usecase.dart';
import '../../domain/usecases/join_course_usecase.dart';
import 'join_course_event.dart';
import 'join_course_state.dart';

class JoinCourseBloc extends Bloc<JoinCourseEvent, JoinCourseState> {
  final GetPublicCoursesUseCase getPublicCoursesUseCase;
  final JoinCourseUseCase joinCourseUseCase;

  int _searchEpoch = 0;

  JoinCourseBloc({
    required this.getPublicCoursesUseCase,
    required this.joinCourseUseCase,
  }) : super(const JoinCourseState()) {
    on<JoinPublicCatalogLoadRequested>(_onCatalogLoadRequested);
    on<JoinPublicCatalogLoadMoreRequested>(_onCatalogLoadMoreRequested);
    on<JoinPublicCatalogSearchChanged>(_onCatalogSearchChanged);
    on<JoinByCodeSubmitted>(_onJoinByCodeSubmitted);
    on<JoinPublicCourseRequested>(_onPublicCourseRequested);
    on<JoinStudentIdSubmitted>(_onStudentIdSubmitted);
    on<JoinEntryCodeSubmitted>(_onEntryCodeSubmitted);
    on<JoinStudentIdPromptDismissed>(_onStudentIdPromptDismissed);
    on<JoinEntryCodePromptDismissed>(_onEntryCodePromptDismissed);
    on<JoinFeedbackCleared>(_onFeedbackCleared);
  }

  Future<void> _onCatalogLoadRequested(
    JoinPublicCatalogLoadRequested event,
    Emitter<JoinCourseState> emit,
  ) async {
    final epoch = ++_searchEpoch;
    final cleanQuery = state.searchQuery.trim();

    emit(
      state.copyWith(
        isLoadingPublic: true,
        publicCatalogError: const FieldUpdate<String?>(null),
        currentPage: 1,
      ),
    );

    final result = await getPublicCoursesUseCase(
      search: cleanQuery.isEmpty ? null : cleanQuery,
      pageIndex: 1,
      pageSize: AppConstants.defaultPageSize,
    );
    if (epoch != _searchEpoch) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoadingPublic: false,
          publicCatalogError: FieldUpdate<String?>(failure.message),
        ),
      ),
      (page) => emit(
        state.copyWith(
          isLoadingPublic: false,
          publicCourses: page.items,
          currentPage: page.pageIndex,
          hasNextPage: page.hasNextPage,
          publicCatalogError: const FieldUpdate<String?>(null),
        ),
      ),
    );
  }

  Future<void> _onCatalogLoadMoreRequested(
    JoinPublicCatalogLoadMoreRequested event,
    Emitter<JoinCourseState> emit,
  ) async {
    if (state.isLoadingPublic ||
        state.isLoadingMorePublic ||
        !state.hasNextPage) {
      return;
    }

    final epoch = _searchEpoch;
    final nextPage = state.currentPage + 1;
    final cleanQuery = state.searchQuery.trim();

    emit(state.copyWith(isLoadingMorePublic: true));

    final result = await getPublicCoursesUseCase(
      search: cleanQuery.isEmpty ? null : cleanQuery,
      pageIndex: nextPage,
      pageSize: AppConstants.defaultPageSize,
    );
    if (epoch != _searchEpoch) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoadingMorePublic: false,
          actionError: FieldUpdate<String?>(failure.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
      (page) {
        final existingIds = state.publicCourses.map((c) => c.courseId).toSet();
        final merged = List<CourseSummary>.from(state.publicCourses)
          ..addAll(page.items.where((c) => !existingIds.contains(c.courseId)));
        emit(
          state.copyWith(
            isLoadingMorePublic: false,
            publicCourses: List<CourseSummary>.unmodifiable(merged),
            currentPage: page.pageIndex,
            hasNextPage: page.hasNextPage,
          ),
        );
      },
    );
  }

  Future<void> _onCatalogSearchChanged(
    JoinPublicCatalogSearchChanged event,
    Emitter<JoinCourseState> emit,
  ) async {
    final epoch = ++_searchEpoch;
    final trimmed = event.query.trim();

    emit(
      state.copyWith(
        searchQuery: trimmed,
        isLoadingPublic: true,
        isLoadingMorePublic: false,
        currentPage: 1,
        publicCatalogError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await getPublicCoursesUseCase(
      search: trimmed.isEmpty ? null : trimmed,
      pageIndex: 1,
      pageSize: AppConstants.defaultPageSize,
    );
    if (epoch != _searchEpoch) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoadingPublic: false,
          publicCatalogError: FieldUpdate<String?>(failure.message),
        ),
      ),
      (page) => emit(
        state.copyWith(
          isLoadingPublic: false,
          publicCourses: page.items,
          currentPage: page.pageIndex,
          hasNextPage: page.hasNextPage,
        ),
      ),
    );
  }

  Future<void> _onJoinByCodeSubmitted(
    JoinByCodeSubmitted event,
    Emitter<JoinCourseState> emit,
  ) async {
    final code = event.code.trim().toUpperCase();
    if (code.isEmpty || state.isJoiningByCode) return;

    final input = JoinCourseInput(generatedCode: code);
    emit(
      state.copyWith(
        isJoiningByCode: true,
        joinByCodeError: const FieldUpdate<String?>(null),
        actionError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await joinCourseUseCase(input);
    if (isClosed) return;

    result.fold(
      (failure) {
        if (failure is StudentIdRequiredFailure) {
          emit(
            state.copyWith(
              isJoiningByCode: false,
              pendingStudentIdInput: FieldUpdate<JoinCourseInput?>(input),
              pendingStudentIdCourseName: const FieldUpdate<String?>(null),
              studentIdError: const FieldUpdate<String?>(null),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            isJoiningByCode: false,
            joinByCodeError: FieldUpdate<String?>(failure.message),
          ),
        );
      },
      (joined) => emit(
        state.copyWith(
          isJoiningByCode: false,
          completedResult: FieldUpdate<JoinCourseResult?>(joined),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onPublicCourseRequested(
    JoinPublicCourseRequested event,
    Emitter<JoinCourseState> emit,
  ) async {
    if (state.joiningCourseId != null) return;
    final course = event.course;
    final input = JoinCourseInput(courseId: course.courseId);

    if (course.idGenType == StudentIdGenerationType.manual) {
      emit(
        state.copyWith(
          pendingStudentIdInput: FieldUpdate<JoinCourseInput?>(input),
          pendingStudentIdCourseName: FieldUpdate<String?>(course.courseName),
          studentIdError: const FieldUpdate<String?>(null),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        joiningCourseId: FieldUpdate<String?>(course.courseId),
        actionError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await joinCourseUseCase(input);
    if (isClosed) return;

    result.fold(
      (failure) {
        if (failure is StudentIdRequiredFailure) {
          emit(
            state.copyWith(
              joiningCourseId: const FieldUpdate<String?>(null),
              pendingStudentIdInput: FieldUpdate<JoinCourseInput?>(input),
              pendingStudentIdCourseName: FieldUpdate<String?>(
                course.courseName,
              ),
              studentIdError: const FieldUpdate<String?>(null),
            ),
          );
          return;
        }
        final msgLower = failure.message.toLowerCase();
        if (msgLower.contains('use the course code') ||
            msgLower.contains('entry code')) {
          emit(
            state.copyWith(
              joiningCourseId: const FieldUpdate<String?>(null),
              pendingEntryCodeCourse: FieldUpdate<CourseSummary?>(course),
              entryCodeError: const FieldUpdate<String?>(null),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            joiningCourseId: const FieldUpdate<String?>(null),
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (joined) => emit(
        state.copyWith(
          joiningCourseId: const FieldUpdate<String?>(null),
          completedResult: FieldUpdate<JoinCourseResult?>(joined),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onStudentIdSubmitted(
    JoinStudentIdSubmitted event,
    Emitter<JoinCourseState> emit,
  ) async {
    final pending = state.pendingStudentIdInput;
    final cleanId = event.studentId.trim();
    if (pending == null || cleanId.isEmpty || state.isSubmittingStudentId) {
      return;
    }

    final retryInput = pending.copyWith(studentIdInCourse: cleanId);
    emit(
      state.copyWith(
        isSubmittingStudentId: true,
        studentIdError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await joinCourseUseCase(retryInput);
    if (isClosed) return;

    result.fold(
      (failure) {
        String errorMsg = failure.message;
        if (failure is ValidationFailure && failure.fieldErrors != null) {
          for (final entry in failure.fieldErrors!.entries) {
            if (entry.key.toLowerCase().contains('student') &&
                entry.value.isNotEmpty) {
              errorMsg = entry.value.first;
              break;
            }
          }
        }
        emit(
          state.copyWith(
            isSubmittingStudentId: false,
            studentIdError: FieldUpdate<String?>(errorMsg),
          ),
        );
      },
      (joined) => emit(
        state.copyWith(
          isSubmittingStudentId: false,
          pendingStudentIdInput: const FieldUpdate<JoinCourseInput?>(null),
          pendingStudentIdCourseName: const FieldUpdate<String?>(null),
          studentIdError: const FieldUpdate<String?>(null),
          completedResult: FieldUpdate<JoinCourseResult?>(joined),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onEntryCodeSubmitted(
    JoinEntryCodeSubmitted event,
    Emitter<JoinCourseState> emit,
  ) async {
    final course = state.pendingEntryCodeCourse;
    final code = event.code.trim().toUpperCase();
    if (course == null || code.isEmpty || state.isSubmittingEntryCode) return;

    final input = JoinCourseInput(
      generatedCode: code,
      courseId: course.courseId,
    );
    emit(
      state.copyWith(
        isSubmittingEntryCode: true,
        entryCodeError: const FieldUpdate<String?>(null),
      ),
    );

    final result = await joinCourseUseCase(input);
    if (isClosed) return;

    result.fold(
      (failure) {
        if (failure is StudentIdRequiredFailure) {
          emit(
            state.copyWith(
              isSubmittingEntryCode: false,
              pendingEntryCodeCourse: const FieldUpdate<CourseSummary?>(null),
              entryCodeError: const FieldUpdate<String?>(null),
              pendingStudentIdInput: FieldUpdate<JoinCourseInput?>(input),
              pendingStudentIdCourseName: FieldUpdate<String?>(
                course.courseName,
              ),
              studentIdError: const FieldUpdate<String?>(null),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            isSubmittingEntryCode: false,
            entryCodeError: FieldUpdate<String?>(failure.message),
          ),
        );
      },
      (joined) => emit(
        state.copyWith(
          isSubmittingEntryCode: false,
          pendingEntryCodeCourse: const FieldUpdate<CourseSummary?>(null),
          entryCodeError: const FieldUpdate<String?>(null),
          completedResult: FieldUpdate<JoinCourseResult?>(joined),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  void _onStudentIdPromptDismissed(
    JoinStudentIdPromptDismissed event,
    Emitter<JoinCourseState> emit,
  ) {
    emit(
      state.copyWith(
        pendingStudentIdInput: const FieldUpdate<JoinCourseInput?>(null),
        pendingStudentIdCourseName: const FieldUpdate<String?>(null),
        studentIdError: const FieldUpdate<String?>(null),
      ),
    );
  }

  void _onEntryCodePromptDismissed(
    JoinEntryCodePromptDismissed event,
    Emitter<JoinCourseState> emit,
  ) {
    emit(
      state.copyWith(
        pendingEntryCodeCourse: const FieldUpdate<CourseSummary?>(null),
        entryCodeError: const FieldUpdate<String?>(null),
      ),
    );
  }

  void _onFeedbackCleared(
    JoinFeedbackCleared event,
    Emitter<JoinCourseState> emit,
  ) {
    emit(
      state.copyWith(
        actionError: const FieldUpdate<String?>(null),
        actionTimestamp: const FieldUpdate<DateTime?>(null),
      ),
    );
  }
}
