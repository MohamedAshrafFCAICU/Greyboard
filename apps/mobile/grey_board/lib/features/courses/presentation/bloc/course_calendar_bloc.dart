import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_calendar_event.dart';
import '../../domain/repositories/i_course_calendar_repository.dart';
import '../../domain/usecases/create_course_calendar_event_usecase.dart';
import '../../domain/usecases/delete_course_calendar_event_usecase.dart';
import '../../domain/usecases/get_course_calendar_events_usecase.dart';
import '../../domain/usecases/update_course_calendar_event_usecase.dart';
import 'course_calendar_event.dart';
import 'course_calendar_state.dart';

class CourseCalendarBlocParams {
  final String courseId;

  const CourseCalendarBlocParams({required this.courseId});
}

class CourseCalendarBloc
    extends Bloc<CourseCalendarEventBase, CourseCalendarState> {
  final String courseId;
  final ICourseCalendarRepository repository;
  final GetCourseCalendarEventsUseCase getCourseCalendarEventsUseCase;
  final CreateCourseCalendarEventUseCase createCourseCalendarEventUseCase;
  final UpdateCourseCalendarEventUseCase updateCourseCalendarEventUseCase;
  final DeleteCourseCalendarEventUseCase deleteCourseCalendarEventUseCase;

  int _loadSeq = 0;
  StreamSubscription<({String courseId, List<CourseCalendarEvent> events})>?
  _updatesSub;
  StreamSubscription<String>? _removedSub;

  CourseCalendarBloc({
    required this.courseId,
    required this.repository,
    required this.getCourseCalendarEventsUseCase,
    required this.createCourseCalendarEventUseCase,
    required this.updateCourseCalendarEventUseCase,
    required this.deleteCourseCalendarEventUseCase,
  }) : super(
         CourseCalendarState.initial(
           cached: repository.getCachedCalendarSync(courseId),
         ),
       ) {
    on<CourseCalendarLoadRequested>(_onLoadRequested);
    on<CourseCalendarDateSelected>(_onDateSelected);
    on<CourseCalendarMonthChanged>(_onMonthChanged);
    on<CourseCalendarTodayRequested>(_onTodayRequested);
    on<CourseCalendarWeekStartToggled>(_onWeekStartToggled);
    on<CourseCalendarEventExpansionToggled>(_onExpansionToggled);
    on<CourseCalendarCreateRequested>(_onCreateRequested);
    on<CourseCalendarUpdateRequested>(_onUpdateRequested);
    on<CourseCalendarDeleteRequested>(_onDeleteRequested);
    on<CourseCalendarUpdatedFromStream>(_onUpdatedFromStream);
    on<CourseCalendarRemovedFromStream>(_onRemovedFromStream);
    on<CourseCalendarFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.calendarUpdates.listen((payload) {
      if (payload.courseId == courseId.trim()) {
        add(CourseCalendarUpdatedFromStream(payload.events));
      }
    });
    _removedSub = repository.courseRemovedEvents.listen((removedId) {
      if (removedId == courseId.trim()) {
        add(const CourseCalendarRemovedFromStream());
      }
    });
  }

  Future<void> _onLoadRequested(
    CourseCalendarLoadRequested event,
    Emitter<CourseCalendarState> emit,
  ) async {
    final seq = ++_loadSeq;
    emit(
      state.hasVisibleContent
          ? state.copyWith(isRefreshing: true)
          : state.clearedFeedback().copyWith(
              status: CourseCalendarStatus.loading,
            ),
    );

    final result = await getCourseCalendarEventsUseCase(
      courseId,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) => emit(
        state.withLoadFailure(failure, isForceRefresh: event.forceRefresh),
      ),
      (events) {
        final validIds = events.map((e) => e.id).toSet();
        final nextExpanded = state.expandedEventIds
            .where(validIds.contains)
            .toSet();
        emit(
          state.copyWith(
            status: CourseCalendarStatus.loaded,
            events: events,
            expandedEventIds: Set<String>.unmodifiable(nextExpanded),
            isHydrated: true,
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onDateSelected(
    CourseCalendarDateSelected event,
    Emitter<CourseCalendarState> emit,
  ) {
    final localDay = CalendarGridHelper.localDateKey(event.date);
    final nextMonth = DateTime(localDay.year, localDay.month, 1);
    emit(state.copyWith(selectedDate: localDay, focusedMonth: nextMonth));
  }

  void _onMonthChanged(
    CourseCalendarMonthChanged event,
    Emitter<CourseCalendarState> emit,
  ) {
    final targetMonth = CalendarGridHelper.clampMonth(
      DateTime(event.month.year, event.month.month, 1),
    );
    if (targetMonth.year == state.focusedMonth.year &&
        targetMonth.month == state.focusedMonth.month) {
      return;
    }
    emit(state.copyWith(focusedMonth: targetMonth));
  }

  void _onTodayRequested(
    CourseCalendarTodayRequested event,
    Emitter<CourseCalendarState> emit,
  ) {
    final today = CalendarGridHelper.localDateKey(DateTime.now());
    emit(
      state.copyWith(
        focusedMonth: DateTime(today.year, today.month, 1),
        selectedDate: today,
      ),
    );
  }

  void _onWeekStartToggled(
    CourseCalendarWeekStartToggled event,
    Emitter<CourseCalendarState> emit,
  ) {
    emit(state.copyWith(startOnSaturday: !state.startOnSaturday));
  }

  void _onExpansionToggled(
    CourseCalendarEventExpansionToggled event,
    Emitter<CourseCalendarState> emit,
  ) {
    final next = Set<String>.of(state.expandedEventIds);
    if (!next.add(event.eventId)) {
      next.remove(event.eventId);
    }
    emit(state.copyWith(expandedEventIds: Set<String>.unmodifiable(next)));
  }

  Future<void> _onCreateRequested(
    CourseCalendarCreateRequested event,
    Emitter<CourseCalendarState> emit,
  ) async {
    if (state.isSubmitting) return;
    emit(
      state.copyWith(
        isSubmitting: true,
        actionError: const FieldUpdate<String?>(null),
        actionErrorCode: const FieldUpdate<String?>(null),
        fieldErrors: const FieldUpdate<Map<String, List<String>>?>(null),
      ),
    );

    final result = await createCourseCalendarEventUseCase(event.input);
    result.fold(
      (f) => emit(state.withMutationFailure(f, isSubmitting: false)),
      (created) {
        final now = DateTime.now();
        final firstLocal = created.isNotEmpty
            ? CalendarGridHelper.localDateKey(created.first.startDateTime)
            : state.selectedDate;
        emit(
          state.copyWith(
            status: CourseCalendarStatus.loaded,
            isHydrated: true,
            isSubmitting: false,
            selectedDate: firstLocal,
            focusedMonth: DateTime(firstLocal.year, firstLocal.month, 1),
            lastMutation: const FieldUpdate<CourseCalendarMutationKind?>(
              CourseCalendarMutationKind.created,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            fieldErrors: const FieldUpdate<Map<String, List<String>>?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(now),
            submitSuccessTimestamp: FieldUpdate<DateTime?>(now),
          ),
        );
      },
    );
  }

  Future<void> _onUpdateRequested(
    CourseCalendarUpdateRequested event,
    Emitter<CourseCalendarState> emit,
  ) async {
    final eventId = event.input.eventId;
    if (state.isSubmitting || state.busyEventIds.contains(eventId)) return;

    emit(
      state.copyWith(
        isSubmitting: true,
        busyEventIds: Set<String>.unmodifiable({
          ...state.busyEventIds,
          eventId,
        }),
        actionError: const FieldUpdate<String?>(null),
        actionErrorCode: const FieldUpdate<String?>(null),
        fieldErrors: const FieldUpdate<Map<String, List<String>>?>(null),
      ),
    );

    final result = await updateCourseCalendarEventUseCase(event.input);
    final nextBusy = Set<String>.unmodifiable(
      Set<String>.of(state.busyEventIds)..remove(eventId),
    );
    result.fold(
      (f) => emit(
        state.withMutationFailure(
          f,
          busyEventIds: nextBusy,
          isSubmitting: false,
        ),
      ),
      (_) {
        final now = DateTime.now();
        emit(
          state.copyWith(
            status: CourseCalendarStatus.loaded,
            isSubmitting: false,
            busyEventIds: nextBusy,
            lastMutation: const FieldUpdate<CourseCalendarMutationKind?>(
              CourseCalendarMutationKind.updated,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            fieldErrors: const FieldUpdate<Map<String, List<String>>?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(now),
            submitSuccessTimestamp: FieldUpdate<DateTime?>(now),
          ),
        );
      },
    );
  }

  Future<void> _onDeleteRequested(
    CourseCalendarDeleteRequested event,
    Emitter<CourseCalendarState> emit,
  ) async {
    final eventId = event.input.eventId;
    if (state.busyEventIds.contains(eventId)) return;

    emit(
      state.copyWith(
        busyEventIds: Set<String>.unmodifiable({
          ...state.busyEventIds,
          eventId,
        }),
      ),
    );

    final result = await deleteCourseCalendarEventUseCase(event.input);
    final nextBusy = Set<String>.unmodifiable(
      Set<String>.of(state.busyEventIds)..remove(eventId),
    );
    result.fold(
      (f) => emit(state.withMutationFailure(f, busyEventIds: nextBusy)),
      (_) {
        final nextExpanded = Set<String>.of(state.expandedEventIds)
          ..remove(eventId);
        emit(
          state.copyWith(
            status: CourseCalendarStatus.loaded,
            busyEventIds: nextBusy,
            expandedEventIds: Set<String>.unmodifiable(nextExpanded),
            lastMutation: const FieldUpdate<CourseCalendarMutationKind?>(
              CourseCalendarMutationKind.deleted,
            ),
            actionError: const FieldUpdate<String?>(null),
            actionErrorCode: const FieldUpdate<String?>(null),
            fieldErrors: const FieldUpdate<Map<String, List<String>>?>(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  void _onUpdatedFromStream(
    CourseCalendarUpdatedFromStream event,
    Emitter<CourseCalendarState> emit,
  ) {
    emit(
      state.copyWith(
        status: CourseCalendarStatus.loaded,
        events: event.events,
        isHydrated: true,
        isRefreshing: false,
      ),
    );
  }

  void _onRemovedFromStream(
    CourseCalendarRemovedFromStream event,
    Emitter<CourseCalendarState> emit,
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
    CourseCalendarFeedbackCleared event,
    Emitter<CourseCalendarState> emit,
  ) => emit(state.clearedFeedback());

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
