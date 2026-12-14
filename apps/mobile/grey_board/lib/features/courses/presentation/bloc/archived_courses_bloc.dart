import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_summary.dart';
import '../../domain/repositories/i_course_repository.dart';
import '../../domain/usecases/get_archived_courses_usecase.dart';
import 'archived_courses_event.dart';
import 'archived_courses_state.dart';

class ArchivedCoursesBloc
    extends Bloc<ArchivedCoursesEvent, ArchivedCoursesState> {
  final ICourseRepository repository;
  final GetArchivedCoursesUseCase getArchivedCoursesUseCase;

  int _loadSeq = 0;
  int _searchEpoch = 0;
  StreamSubscription<List<CourseSummary>>? _updatesSub;

  ArchivedCoursesBloc({
    required this.repository,
    required this.getArchivedCoursesUseCase,
  }) : super(_seedInitialState(repository)) {
    on<ArchivedCoursesLoadRequested>(_onLoadRequested);
    on<ArchivedCoursesSearchChanged>(_onSearchChanged);
    on<ArchivedCoursesUpdatedFromStream>(_onUpdatedFromStream);
    on<ArchivedCoursesFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.archivedCoursesUpdates.listen((updated) {
      add(ArchivedCoursesUpdatedFromStream(updated));
    });
  }

  static ArchivedCoursesState _seedInitialState(ICourseRepository repository) {
    final snapshot = repository.getCachedArchivedSync();
    if (snapshot != null &&
        (snapshot.items.isNotEmpty || snapshot.isHydrated)) {
      return ArchivedCoursesState(
        status: ArchivedCoursesStatus.loaded,
        courses: snapshot.items,
      );
    }
    return const ArchivedCoursesState();
  }

  Future<void> _onLoadRequested(
    ArchivedCoursesLoadRequested event,
    Emitter<ArchivedCoursesState> emit,
  ) async {
    final seq = ++_loadSeq;
    final cleanQuery = state.searchQuery.trim();
    final hasVisibleData =
        state.courses.isNotEmpty ||
        state.status == ArchivedCoursesStatus.loaded;

    if (hasVisibleData) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(
        state.clearedFeedback().copyWith(status: ArchivedCoursesStatus.loading),
      );
    }

    final result = await getArchivedCoursesUseCase(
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
              status: ArchivedCoursesStatus.error,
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
            status: ArchivedCoursesStatus.loaded,
            courses: courses,
            isRefreshing: false,
          ),
        );
      },
    );
  }

  Future<void> _onSearchChanged(
    ArchivedCoursesSearchChanged event,
    Emitter<ArchivedCoursesState> emit,
  ) async {
    final epoch = ++_searchEpoch;
    final trimmed = event.query.trim();

    if (trimmed.isEmpty) {
      final snapshot = repository.getCachedArchivedSync();
      if (snapshot != null) {
        emit(
          state.copyWith(
            status: ArchivedCoursesStatus.loaded,
            courses: snapshot.items,
            searchQuery: '',
            isSearching: false,
            isRefreshing: false,
          ),
        );
      }
      final result = await getArchivedCoursesUseCase(forceRefresh: false);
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
            status: ArchivedCoursesStatus.loaded,
            courses: courses,
            searchQuery: '',
            isSearching: false,
          ),
        ),
      );
      return;
    }

    emit(state.copyWith(searchQuery: trimmed, isSearching: true));
    final result = await getArchivedCoursesUseCase(search: trimmed);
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
          status: ArchivedCoursesStatus.loaded,
          courses: courses,
          isSearching: false,
        ),
      ),
    );
  }

  void _onUpdatedFromStream(
    ArchivedCoursesUpdatedFromStream event,
    Emitter<ArchivedCoursesState> emit,
  ) {
    if (state.searchQuery.trim().isNotEmpty) return;
    emit(
      state.copyWith(
        status: ArchivedCoursesStatus.loaded,
        courses: event.courses,
        isRefreshing: false,
      ),
    );
  }

  void _onFeedbackCleared(
    ArchivedCoursesFeedbackCleared event,
    Emitter<ArchivedCoursesState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    return super.close();
  }
}
