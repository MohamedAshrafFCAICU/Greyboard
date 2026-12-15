import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_attendance.dart';
import '../../domain/repositories/i_course_attendance_repository.dart';
import '../../domain/usecases/add_student_attendance_usecase.dart';
import '../../domain/usecases/delete_attendance_topic_usecase.dart';
import '../../domain/usecases/generate_attendance_qr_usecase.dart';
import '../../domain/usecases/get_course_attendance_usecase.dart';
import '../../domain/usecases/publish_attendance_grades_usecase.dart';
import '../../domain/usecases/remove_attendance_scan_usecase.dart';
import '../../domain/usecases/scan_attendance_code_usecase.dart';
import 'course_attendance_event.dart';
import 'course_attendance_state.dart';

class CourseAttendanceBlocParams {
  final String courseId;
  final bool? isStudentView;

  const CourseAttendanceBlocParams({
    required this.courseId,
    this.isStudentView,
  });
}

class CourseAttendanceBloc
    extends Bloc<CourseAttendanceEvent, CourseAttendanceState> {
  final String courseId;
  final ICourseAttendanceRepository repository;
  final GetCourseAttendanceUseCase getCourseAttendanceUseCase;
  final GenerateAttendanceQrUseCase generateAttendanceQrUseCase;
  final AddStudentAttendanceUseCase addStudentAttendanceUseCase;
  final RemoveAttendanceScanUseCase removeAttendanceScanUseCase;
  final DeleteAttendanceTopicUseCase deleteAttendanceTopicUseCase;
  final PublishAttendanceGradesUseCase publishAttendanceGradesUseCase;
  final ScanAttendanceCodeUseCase scanAttendanceCodeUseCase;

  int _loadSeq = 0;
  StreamSubscription<CourseAttendanceSnapshot>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  CourseAttendanceBloc({
    required this.courseId,
    bool? initialIsStudentView,
    required this.repository,
    required this.getCourseAttendanceUseCase,
    required this.generateAttendanceQrUseCase,
    required this.addStudentAttendanceUseCase,
    required this.removeAttendanceScanUseCase,
    required this.deleteAttendanceTopicUseCase,
    required this.publishAttendanceGradesUseCase,
    required this.scanAttendanceCodeUseCase,
  }) : super(
         _seedInitialState(
           repository,
           courseId,
           isStudentView: initialIsStudentView,
         ),
       ) {
    on<CourseAttendanceLoadRequested>(_onLoadRequested);
    on<CourseAttendanceTopicExpansionToggled>(_onTopicExpansionToggled);
    on<CourseAttendanceGenerateQrRequested>(_onGenerateQrRequested);
    on<CourseAttendanceAddStudentRequested>(_onAddStudentRequested);
    on<CourseAttendanceRemoveScanRequested>(_onRemoveScanRequested);
    on<CourseAttendanceDeleteTopicRequested>(_onDeleteTopicRequested);
    on<CourseAttendancePublishGradesRequested>(_onPublishGradesRequested);
    on<CourseAttendanceScanCodeRequested>(_onScanCodeRequested);
    on<CourseAttendanceActiveQrCleared>(_onActiveQrCleared);
    on<CourseAttendanceUpdatedFromStream>(_onUpdatedFromStream);
    on<CourseAttendanceRemovedFromStream>(_onRemovedFromStream);
    on<CourseAttendanceFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.attendanceUpdates.listen((snapshot) {
      if (snapshot.courseId == courseId.trim()) {
        add(CourseAttendanceUpdatedFromStream(snapshot));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim()) {
        add(const CourseAttendanceRemovedFromStream());
      }
    });
  }

  static CourseAttendanceState _seedInitialState(
    ICourseAttendanceRepository repository,
    String courseId, {
    bool? isStudentView,
  }) {
    final cached = repository.getCachedAttendanceSync(
      courseId,
      isStudentView: isStudentView,
    );
    if (cached != null) {
      return CourseAttendanceState(
        status: CourseAttendanceStatus.loaded,
        snapshot: cached.snapshot,
      );
    }
    return const CourseAttendanceState();
  }

  Future<void> _onLoadRequested(
    CourseAttendanceLoadRequested event,
    Emitter<CourseAttendanceState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasMatchingRoleCache =
        state.hasVisibleContent && state.isStudentView == event.isStudentView;

    emit(
      hasMatchingRoleCache
          ? state.copyWith(isRefreshing: true)
          : state.clearedFeedback().copyWith(
              status: CourseAttendanceStatus.loading,
              snapshot:
                  state.hasVisibleContent &&
                      state.isStudentView != event.isStudentView
                  ? const FieldUpdate<CourseAttendanceSnapshot?>(null)
                  : null,
            ),
    );

    final result = await getCourseAttendanceUseCase(
      courseId,
      isStudentView: event.isStudentView,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) => emit(
        state.withLoadFailure(failure, isForceRefresh: event.forceRefresh),
      ),
      (snapshot) {
        final validIds = snapshot.topics.map((t) => t.id).toSet();
        final nextExpanded = state.expandedTopicIds
            .where(validIds.contains)
            .toSet();
        emit(
          state.copyWith(
            status: CourseAttendanceStatus.loaded,
            snapshot: FieldUpdate<CourseAttendanceSnapshot?>(snapshot),
            expandedTopicIds: Set<String>.unmodifiable(nextExpanded),
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onTopicExpansionToggled(
    CourseAttendanceTopicExpansionToggled event,
    Emitter<CourseAttendanceState> emit,
  ) {
    final next = Set<String>.of(state.expandedTopicIds);
    if (!next.add(event.topicId)) {
      next.remove(event.topicId);
    }
    emit(state.copyWith(expandedTopicIds: Set<String>.unmodifiable(next)));
  }

  Future<void> _onGenerateQrRequested(
    CourseAttendanceGenerateQrRequested event,
    Emitter<CourseAttendanceState> emit,
  ) async {
    if (state.isGeneratingQr) return;
    emit(state.copyWith(isGeneratingQr: true));

    final result = await generateAttendanceQrUseCase(event.input);
    result.fold(
      (f) => emit(state.withMutationFailure(f, isGeneratingQr: false)),
      (payload) {
        emit(
          state.copyWith(
            status: CourseAttendanceStatus.loaded,
            snapshot: FieldUpdate<CourseAttendanceSnapshot?>(payload.snapshot),
            isGeneratingQr: false,
            activeQr: FieldUpdate<GeneratedAttendanceQr?>(payload.qr),
            qrDisplayEpoch: FieldUpdate<DateTime?>(DateTime.now()),
            lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(
              CourseAttendanceMutationKind.qrGenerated,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onAddStudentRequested(
    CourseAttendanceAddStudentRequested event,
    Emitter<CourseAttendanceState> emit,
  ) async {
    if (state.isAddingStudent) return;
    final topicId = event.input.attendanceId;
    emit(
      state.copyWith(
        isAddingStudent: true,
        busyTopicIds: Set<String>.unmodifiable({
          ...state.busyTopicIds,
          topicId,
        }),
      ),
    );

    final result = await addStudentAttendanceUseCase(event.input);
    final nextBusyTopics = Set<String>.unmodifiable(
      Set<String>.of(state.busyTopicIds)..remove(topicId),
    );
    result.fold(
      (f) => emit(
        state.withMutationFailure(
          f,
          isAddingStudent: false,
          busyTopicIds: nextBusyTopics,
        ),
      ),
      (snapshot) {
        final nextExpanded = Set<String>.unmodifiable({
          ...state.expandedTopicIds,
          topicId,
        });
        emit(
          state.copyWith(
            status: CourseAttendanceStatus.loaded,
            snapshot: FieldUpdate<CourseAttendanceSnapshot?>(snapshot),
            expandedTopicIds: nextExpanded,
            isAddingStudent: false,
            busyTopicIds: nextBusyTopics,
            lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(
              CourseAttendanceMutationKind.studentAdded,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onRemoveScanRequested(
    CourseAttendanceRemoveScanRequested event,
    Emitter<CourseAttendanceState> emit,
  ) async {
    final scanId = event.input.scanId;
    if (state.busyScanIds.contains(scanId)) return;

    emit(
      state.copyWith(
        busyScanIds: Set<String>.unmodifiable({...state.busyScanIds, scanId}),
      ),
    );

    final result = await removeAttendanceScanUseCase(event.input);
    final nextBusyScans = Set<String>.unmodifiable(
      Set<String>.of(state.busyScanIds)..remove(scanId),
    );
    result.fold(
      (f) => emit(state.withMutationFailure(f, busyScanIds: nextBusyScans)),
      (snapshot) {
        emit(
          state.copyWith(
            status: CourseAttendanceStatus.loaded,
            snapshot: FieldUpdate<CourseAttendanceSnapshot?>(snapshot),
            busyScanIds: nextBusyScans,
            lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(
              CourseAttendanceMutationKind.scanRemoved,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onDeleteTopicRequested(
    CourseAttendanceDeleteTopicRequested event,
    Emitter<CourseAttendanceState> emit,
  ) async {
    final topicId = event.input.attendanceId;
    if (state.busyTopicIds.contains(topicId)) return;

    emit(
      state.copyWith(
        busyTopicIds: Set<String>.unmodifiable({
          ...state.busyTopicIds,
          topicId,
        }),
      ),
    );

    final result = await deleteAttendanceTopicUseCase(event.input);
    final nextBusyTopics = Set<String>.unmodifiable(
      Set<String>.of(state.busyTopicIds)..remove(topicId),
    );
    result.fold(
      (f) => emit(state.withMutationFailure(f, busyTopicIds: nextBusyTopics)),
      (snapshot) {
        final nextExpanded = Set<String>.of(state.expandedTopicIds)
          ..remove(topicId);
        emit(
          state.copyWith(
            status: CourseAttendanceStatus.loaded,
            snapshot: FieldUpdate<CourseAttendanceSnapshot?>(snapshot),
            expandedTopicIds: Set<String>.unmodifiable(nextExpanded),
            busyTopicIds: nextBusyTopics,
            lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(
              CourseAttendanceMutationKind.topicDeleted,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onPublishGradesRequested(
    CourseAttendancePublishGradesRequested event,
    Emitter<CourseAttendanceState> emit,
  ) async {
    final topicId = event.input.attendanceId;
    if (state.busyTopicIds.contains(topicId)) return;

    emit(
      state.copyWith(
        busyTopicIds: Set<String>.unmodifiable({
          ...state.busyTopicIds,
          topicId,
        }),
      ),
    );

    final result = await publishAttendanceGradesUseCase(event.input);
    final nextBusyTopics = Set<String>.unmodifiable(
      Set<String>.of(state.busyTopicIds)..remove(topicId),
    );
    result.fold(
      (f) => emit(state.withMutationFailure(f, busyTopicIds: nextBusyTopics)),
      (_) {
        emit(
          state.copyWith(
            busyTopicIds: nextBusyTopics,
            lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(
              CourseAttendanceMutationKind.gradesPublished,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onScanCodeRequested(
    CourseAttendanceScanCodeRequested event,
    Emitter<CourseAttendanceState> emit,
  ) async {
    if (state.isCheckingIn) return;
    emit(state.copyWith(isCheckingIn: true));

    final result = await scanAttendanceCodeUseCase(event.input);
    result.fold(
      (f) => emit(state.withMutationFailure(f, isCheckingIn: false)),
      (_) {
        emit(
          state.copyWith(
            isCheckingIn: false,
            lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(
              CourseAttendanceMutationKind.checkedIn,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _onActiveQrCleared(
    CourseAttendanceActiveQrCleared event,
    Emitter<CourseAttendanceState> emit,
  ) {
    if (state.activeQr == null) return;
    emit(
      state.copyWith(activeQr: const FieldUpdate<GeneratedAttendanceQr?>(null)),
    );
  }

  void _onUpdatedFromStream(
    CourseAttendanceUpdatedFromStream event,
    Emitter<CourseAttendanceState> emit,
  ) {
    emit(
      state.copyWith(
        status: CourseAttendanceStatus.loaded,
        snapshot: FieldUpdate<CourseAttendanceSnapshot?>(event.snapshot),
        isRefreshing: false,
      ),
    );
  }

  void _onRemovedFromStream(
    CourseAttendanceRemovedFromStream event,
    Emitter<CourseAttendanceState> emit,
  ) {
    if (state.accessRevoked) return;
    emit(
      state.copyWith(
        accessRevoked: true,
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  void _onFeedbackCleared(
    CourseAttendanceFeedbackCleared event,
    Emitter<CourseAttendanceState> emit,
  ) => emit(state.clearedFeedback());

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
