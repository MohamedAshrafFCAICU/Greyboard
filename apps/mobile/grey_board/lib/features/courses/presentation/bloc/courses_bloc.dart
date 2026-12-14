import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_summary.dart';
import '../../domain/repositories/i_course_repository.dart';
import '../../domain/usecases/get_enrolled_courses_usecase.dart';
import 'courses_event.dart';
import 'courses_state.dart';

class CoursesBloc extends Bloc<CoursesEvent, CoursesState> {
  final ICourseRepository repository;
  final GetEnrolledCoursesUseCase getEnrolledCoursesUseCase;

  int _loadSeq = 0;
  int _searchEpoch = 0;
  StreamSubscription<List<CourseSummary>>? _updatesSub;

  CoursesBloc({
    required this.repository,
    required this.getEnrolledCoursesUseCase,
  }) : super(_seedInitialState(repository)) {
    on<CoursesLoadRequested>(_onLoadRequested);
    on<CoursesSearchChanged>(_onSearchChanged);
    on<CoursesUpdatedFromStream>(_onUpdatedFromStream);
    on<CoursesFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.enrolledCoursesUpdates.listen((updated) {
      add(CoursesUpdatedFromStream(updated));
    });
  }

  static CoursesState _seedInitialState(ICourseRepository repository) {
    final snapshot = repository.getCachedEnrolledSync();
    if (snapshot != null &&
        (snapshot.items.isNotEmpty || snapshot.isHydrated)) {
      return CoursesState(
        status: CoursesStatus.loaded,
        courses: snapshot.items,
      );
    }
    return const CoursesState();
  }

  Future<void> _onLoadRequested(
    CoursesLoadRequested event,
    Emitter<CoursesState> emit,
  ) async {
    final seq = ++_loadSeq;
    final cleanQuery = state.searchQuery.trim();
    final hasVisibleData =
        state.courses.isNotEmpty || state.status == CoursesStatus.loaded;

    if (hasVisibleData) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(state.clearedFeedback().copyWith(status: CoursesStatus.loading));
    }

    final result = await getEnrolledCoursesUseCase(
      search: cleanQuery.isEmpty ? null : cleanQuery,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) {
        if (hasVisibleData) {
          emit(
            state.copyWith(
              isRefreshing: false,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        } else {
          emit(
            state.copyWith(
              status: CoursesStatus.error,
              isRefreshing: false,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        }
      },
      (courses) {
        emit(
          state.copyWith(
            status: CoursesStatus.loaded,
            courses: courses,
            isRefreshing: false,
          ),
        );
      },
    );
  }

  Future<void> _onSearchChanged(
    CoursesSearchChanged event,
    Emitter<CoursesState> emit,
  ) async {
    final epoch = ++_searchEpoch;
    final trimmed = event.query.trim();

    if (trimmed.isEmpty) {
      // 0ms instant clear: restore cached list with forceRefresh: false.
      final snapshot = repository.getCachedEnrolledSync();
      if (snapshot != null) {
        emit(
          state.copyWith(
            status: CoursesStatus.loaded,
            courses: snapshot.items,
            searchQuery: '',
            isSearching: false,
            isRefreshing: false,
          ),
        );
      }
      final result = await getEnrolledCoursesUseCase(forceRefresh: false);
      if (epoch != _searchEpoch) return;
      result.fold(
        (failure) => emit(
          state.copyWith(
            searchQuery: '',
            isSearching: false,
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        ),
        (courses) => emit(
          state.copyWith(
            status: CoursesStatus.loaded,
            courses: courses,
            searchQuery: '',
            isSearching: false,
          ),
        ),
      );
      return;
    }

    emit(state.copyWith(searchQuery: trimmed, isSearching: true));
    final result = await getEnrolledCoursesUseCase(search: trimmed);
    if (epoch != _searchEpoch) return;

    result.fold(
      (failure) => emit(
        state.copyWith(
          isSearching: false,
          actionError: FieldUpdate<String?>(failure.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
      (courses) => emit(
        state.copyWith(
          status: CoursesStatus.loaded,
          courses: courses,
          isSearching: false,
        ),
      ),
    );
  }

  void _onUpdatedFromStream(
    CoursesUpdatedFromStream event,
    Emitter<CoursesState> emit,
  ) {
    if (state.searchQuery.trim().isNotEmpty) return;
    emit(
      state.copyWith(
        status: CoursesStatus.loaded,
        courses: event.courses,
        isRefreshing: false,
      ),
    );
  }

  void _onFeedbackCleared(
    CoursesFeedbackCleared event,
    Emitter<CoursesState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    return super.close();
  }
}
