import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_workspace_tab.dart';
import '../../domain/repositories/i_course_repository.dart';
import '../../domain/usecases/archive_course_usecase.dart';
import '../../domain/usecases/get_course_detail_usecase.dart';
import '../../domain/usecases/leave_course_usecase.dart';
import '../../domain/usecases/unarchive_course_usecase.dart';
import 'course_workspace_event.dart';
import 'course_workspace_state.dart';

class CourseWorkspaceBlocParams {
  final String courseId;
  final CourseWorkspaceTab initialTab;
  final bool? isArchivedHint;

  const CourseWorkspaceBlocParams({
    required this.courseId,
    this.initialTab = CourseWorkspaceTab.announcements,
    this.isArchivedHint,
  });
}

class CourseWorkspaceBloc
    extends Bloc<CourseWorkspaceEvent, CourseWorkspaceState> {
  static const String archivedMessageKey = 'course_archived';
  static const String unarchivedMessageKey = 'course_unarchived';

  final String courseId;
  final bool? isArchivedHint;
  final ICourseRepository repository;
  final GetCourseDetailUseCase getCourseDetailUseCase;
  final LeaveCourseUseCase leaveCourseUseCase;
  final ArchiveCourseUseCase archiveCourseUseCase;
  final UnarchiveCourseUseCase unarchiveCourseUseCase;

  int _loadSeq = 0;
  StreamSubscription<CourseDetail>? _detailSub;
  StreamSubscription<String>? _removedSub;

  CourseWorkspaceBloc({
    required this.courseId,
    CourseWorkspaceTab initialTab = CourseWorkspaceTab.announcements,
    this.isArchivedHint,
    required this.repository,
    required this.getCourseDetailUseCase,
    required this.leaveCourseUseCase,
    ArchiveCourseUseCase? archiveCourseUseCase,
    UnarchiveCourseUseCase? unarchiveCourseUseCase,
  }) : archiveCourseUseCase =
           archiveCourseUseCase ?? ArchiveCourseUseCase(repository),
       unarchiveCourseUseCase =
           unarchiveCourseUseCase ?? UnarchiveCourseUseCase(repository),
       super(
         _seedInitialState(
           repository: repository,
           courseId: courseId,
           initialTab: initialTab,
           isArchivedHint: isArchivedHint,
         ),
       ) {
    on<CourseWorkspaceLoadRequested>(_onLoadRequested);
    on<CourseWorkspaceTabSelected>(_onTabSelected);
    on<CourseWorkspaceLeaveRequested>(_onLeaveRequested);
    on<CourseWorkspaceArchiveToggled>(_onArchiveToggled);
    on<CourseWorkspaceDetailUpdatedFromStream>(_onDetailUpdatedFromStream);
    on<CourseWorkspaceRemovedFromStream>(_onRemovedFromStream);
    on<CourseWorkspaceFeedbackCleared>(_onFeedbackCleared);

    _detailSub = repository.courseDetailUpdates.listen((detail) {
      if (detail.courseId == courseId.trim()) {
        add(CourseWorkspaceDetailUpdatedFromStream(detail));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim() && !state.didLeave) {
        add(const CourseWorkspaceRemovedFromStream());
      }
    });
  }

  static CourseWorkspaceState _seedInitialState({
    required ICourseRepository repository,
    required String courseId,
    required CourseWorkspaceTab initialTab,
    bool? isArchivedHint,
  }) {
    final cached = repository.getCachedCourseDetailSync(
      courseId,
      isArchivedHint: isArchivedHint,
    );
    if (cached != null) {
      return CourseWorkspaceState(
        status: CourseWorkspaceStatus.loaded,
        course: cached,
        activeTab: CourseWorkspaceTab.resolveTabForRole(
          initialTab,
          cached.userRole,
        ),
      );
    }
    return CourseWorkspaceState(activeTab: initialTab);
  }

  Future<void> _onLoadRequested(
    CourseWorkspaceLoadRequested event,
    Emitter<CourseWorkspaceState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasVisible = state.course != null;

    if (hasVisible) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(
        state.clearedFeedback().copyWith(status: CourseWorkspaceStatus.loading),
      );
    }

    final result = await getCourseDetailUseCase(
      courseId,
      forceRefresh: event.forceRefresh,
      isArchivedHint: isArchivedHint,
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
        final errorCode = failure is ServerFailure ? failure.errorCode : null;
        if (hasVisible) {
          if (!event.forceRefresh && failure.isPassiveConnectivityFailure) {
            emit(state.copyWith(isRefreshing: false));
            return;
          }
          emit(
            state.copyWith(
              isRefreshing: false,
              actionError: FieldUpdate<String?>(failure.message),
              actionErrorCode: FieldUpdate<String?>(errorCode),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        } else {
          emit(
            state.copyWith(
              status: CourseWorkspaceStatus.error,
              isRefreshing: false,
              actionError: FieldUpdate<String?>(failure.message),
              actionErrorCode: FieldUpdate<String?>(errorCode),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        }
      },
      (detail) {
        final effectiveTab = CourseWorkspaceTab.resolveTabForRole(
          state.activeTab,
          detail.userRole,
        );
        emit(
          state.copyWith(
            status: CourseWorkspaceStatus.loaded,
            course: FieldUpdate<CourseDetail?>(detail),
            activeTab: effectiveTab,
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onTabSelected(
    CourseWorkspaceTabSelected event,
    Emitter<CourseWorkspaceState> emit,
  ) {
    final role = state.course?.userRole;
    final resolved = role != null
        ? CourseWorkspaceTab.resolveTabForRole(event.tab, role)
        : event.tab;
    if (resolved == state.activeTab) return;
    emit(state.copyWith(activeTab: resolved));
  }

  Future<void> _onLeaveRequested(
    CourseWorkspaceLeaveRequested event,
    Emitter<CourseWorkspaceState> emit,
  ) async {
    if (state.isLeaving) return;
    emit(state.copyWith(isLeaving: true));

    final result = await leaveCourseUseCase(courseId);
    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              isLeaving: false,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            isLeaving: false,
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (_) {
        emit(
          state.copyWith(
            isLeaving: false,
            didLeave: true,
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onArchiveToggled(
    CourseWorkspaceArchiveToggled event,
    Emitter<CourseWorkspaceState> emit,
  ) async {
    if (state.isArchiving || state.isLeaving) return;
    emit(state.clearedFeedback().copyWith(isArchiving: true));

    final result = event.archive
        ? await archiveCourseUseCase(courseId)
        : await unarchiveCourseUseCase(courseId);
    if (isClosed) return;

    result.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(
            state.copyWith(
              isArchiving: false,
              accessRevoked: true,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
          return;
        }
        final errorCode = failure is ServerFailure ? failure.errorCode : null;
        emit(
          state.copyWith(
            isArchiving: false,
            actionError: FieldUpdate<String?>(failure.message),
            actionErrorCode: FieldUpdate<String?>(errorCode),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (updated) {
        emit(
          state.copyWith(
            status: CourseWorkspaceStatus.loaded,
            course: FieldUpdate<CourseDetail?>(updated),
            isArchiving: false,
            actionMessage: FieldUpdate<String?>(
              event.archive ? archivedMessageKey : unarchivedMessageKey,
            ),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _onDetailUpdatedFromStream(
    CourseWorkspaceDetailUpdatedFromStream event,
    Emitter<CourseWorkspaceState> emit,
  ) {
    final effectiveTab = CourseWorkspaceTab.resolveTabForRole(
      state.activeTab,
      event.detail.userRole,
    );
    emit(
      state.copyWith(
        status: CourseWorkspaceStatus.loaded,
        course: FieldUpdate<CourseDetail?>(event.detail),
        activeTab: effectiveTab,
        isRefreshing: false,
      ),
    );
  }

  void _onRemovedFromStream(
    CourseWorkspaceRemovedFromStream event,
    Emitter<CourseWorkspaceState> emit,
  ) {
    if (state.accessRevoked || state.didLeave) return;
    emit(
      state.copyWith(
        accessRevoked: true,
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onFeedbackCleared(
    CourseWorkspaceFeedbackCleared event,
    Emitter<CourseWorkspaceState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    await _detailSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
