import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/entities/calendar_filter.dart';
import '../../domain/repositories/i_calendar_repository.dart';
import '../../domain/usecases/create_personal_event_usecase.dart';
import '../../domain/usecases/delete_personal_event_usecase.dart';
import '../../domain/usecases/get_aggregated_calendar_usecase.dart';
import '../../domain/usecases/update_personal_event_usecase.dart';
import 'calendar_event.dart';
import 'calendar_state.dart';

class CalendarBloc extends Bloc<CalendarEventBase, CalendarState> {
  final ICalendarRepository repository;
  final GetAggregatedCalendarUseCase getAggregatedCalendarUseCase;
  final CreatePersonalEventUseCase createPersonalEventUseCase;
  final UpdatePersonalEventUseCase updatePersonalEventUseCase;
  final DeletePersonalEventUseCase deletePersonalEventUseCase;

  int _loadSeq = 0;
  StreamSubscription<List<CalendarEvent>>? _updatesSub;

  CalendarBloc({
    required this.repository,
    required this.getAggregatedCalendarUseCase,
    required this.createPersonalEventUseCase,
    required this.updatePersonalEventUseCase,
    required this.deletePersonalEventUseCase,
  }) : super(
         CalendarState.initial(cached: repository.getCachedCalendarSync()),
       ) {
    on<CalendarLoadRequested>(_onLoadRequested);
    on<CalendarDateSelected>(_onDateSelected);
    on<CalendarMonthChanged>(_onMonthChanged);
    on<CalendarTodayRequested>(_onTodayRequested);
    on<CalendarWeekStartToggled>(_onWeekStartToggled);
    on<CalendarSourceFilterChanged>(_onSourceFilterChanged);
    on<CalendarCourseFilterSelected>(_onCourseFilterSelected);
    on<CalendarEventExpansionToggled>(_onExpansionToggled);
    on<CalendarCreateRequested>(_onCreateRequested);
    on<CalendarUpdateRequested>(_onUpdateRequested);
    on<CalendarDeleteRequested>(_onDeleteRequested);
    on<CalendarUpdatedFromStream>(_onUpdatedFromStream);
    on<CalendarFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.calendarUpdates.listen(
      (events) => add(CalendarUpdatedFromStream(events)),
    );
  }

  String? _reconcileCourseFilter(
    List<CalendarEvent> events,
    CalendarSourceFilter sourceFilter,
    String? currentCourseId,
  ) {
    if (sourceFilter == CalendarSourceFilter.personal) return null;
    final trimmed = currentCourseId?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final stillPresent = events.any((e) => e.isCourse && e.courseId == trimmed);
    return stillPresent ? trimmed : null;
  }

  Future<void> _onLoadRequested(
    CalendarLoadRequested event,
    Emitter<CalendarState> emit,
  ) async {
    final seq = ++_loadSeq;
    emit(
      state.hasVisibleContent
          ? state.copyWith(isRefreshing: true)
          : state.clearedFeedback().copyWith(status: CalendarStatus.loading),
    );

    final result = await getAggregatedCalendarUseCase(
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
        final nextCourseId = _reconcileCourseFilter(
          events,
          state.sourceFilter,
          state.selectedCourseId,
        );
        emit(
          state.copyWith(
            status: CalendarStatus.loaded,
            events: events,
            selectedCourseId: FieldUpdate<String?>(nextCourseId),
            expandedEventIds: Set<String>.unmodifiable(nextExpanded),
            isHydrated: true,
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onDateSelected(
    CalendarDateSelected event,
    Emitter<CalendarState> emit,
  ) {
    final localDay = CalendarGridHelper.localDateKey(event.date);
    final nextMonth = CalendarGridHelper.clampMonth(
      DateTime(localDay.year, localDay.month, 1),
    );
    emit(state.copyWith(selectedDate: localDay, focusedMonth: nextMonth));
  }

  void _onMonthChanged(
    CalendarMonthChanged event,
    Emitter<CalendarState> emit,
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
    CalendarTodayRequested event,
    Emitter<CalendarState> emit,
  ) {
    final today = CalendarGridHelper.localDateKey(DateTime.now());
    emit(
      state.copyWith(
        focusedMonth: CalendarGridHelper.clampMonth(
          DateTime(today.year, today.month, 1),
        ),
        selectedDate: today,
      ),
    );
  }

  void _onWeekStartToggled(
    CalendarWeekStartToggled event,
    Emitter<CalendarState> emit,
  ) {
    emit(state.copyWith(startOnSaturday: !state.startOnSaturday));
  }

  void _onSourceFilterChanged(
    CalendarSourceFilterChanged event,
    Emitter<CalendarState> emit,
  ) {
    final nextCourseId = event.filter == CalendarSourceFilter.personal
        ? null
        : _reconcileCourseFilter(
            state.events,
            event.filter,
            state.selectedCourseId,
          );
    emit(
      state.copyWith(
        sourceFilter: event.filter,
        selectedCourseId: FieldUpdate<String?>(nextCourseId),
      ),
    );
  }

  void _onCourseFilterSelected(
    CalendarCourseFilterSelected event,
    Emitter<CalendarState> emit,
  ) {
    if (state.sourceFilter == CalendarSourceFilter.personal) {
      emit(
        state.copyWith(
          sourceFilter: CalendarSourceFilter.courses,
          selectedCourseId: FieldUpdate<String?>(event.courseId),
        ),
      );
      return;
    }
    emit(
      state.copyWith(selectedCourseId: FieldUpdate<String?>(event.courseId)),
    );
  }

  void _onExpansionToggled(
    CalendarEventExpansionToggled event,
    Emitter<CalendarState> emit,
  ) {
    final next = Set<String>.of(state.expandedEventIds);
    if (!next.add(event.eventId)) {
      next.remove(event.eventId);
    }
    emit(state.copyWith(expandedEventIds: Set<String>.unmodifiable(next)));
  }

  Future<void> _onCreateRequested(
    CalendarCreateRequested event,
    Emitter<CalendarState> emit,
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

    final result = await createPersonalEventUseCase(event.input);
    result.fold(
      (f) => emit(state.withMutationFailure(f, isSubmitting: false)),
      (created) {
        final now = DateTime.now();
        final firstLocal = created.isNotEmpty
            ? CalendarGridHelper.localDateKey(created.first.startDateTime)
            : state.selectedDate;
        emit(
          state.copyWith(
            status: CalendarStatus.loaded,
            isHydrated: true,
            isSubmitting: false,
            selectedDate: firstLocal,
            focusedMonth: CalendarGridHelper.clampMonth(
              DateTime(firstLocal.year, firstLocal.month, 1),
            ),
            lastMutation: const FieldUpdate<CalendarMutationKind?>(
              CalendarMutationKind.created,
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
    CalendarUpdateRequested event,
    Emitter<CalendarState> emit,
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

    final result = await updatePersonalEventUseCase(event.input);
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
            status: CalendarStatus.loaded,
            isSubmitting: false,
            busyEventIds: nextBusy,
            lastMutation: const FieldUpdate<CalendarMutationKind?>(
              CalendarMutationKind.updated,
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
    CalendarDeleteRequested event,
    Emitter<CalendarState> emit,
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

    final result = await deletePersonalEventUseCase(event.input);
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
            status: CalendarStatus.loaded,
            busyEventIds: nextBusy,
            expandedEventIds: Set<String>.unmodifiable(nextExpanded),
            lastMutation: const FieldUpdate<CalendarMutationKind?>(
              CalendarMutationKind.deleted,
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
    CalendarUpdatedFromStream event,
    Emitter<CalendarState> emit,
  ) {
    final validIds = event.events.map((e) => e.id).toSet();
    final nextExpanded = state.expandedEventIds
        .where(validIds.contains)
        .toSet();
    final nextCourseId = _reconcileCourseFilter(
      event.events,
      state.sourceFilter,
      state.selectedCourseId,
    );
    emit(
      state.copyWith(
        status: CalendarStatus.loaded,
        events: event.events,
        selectedCourseId: FieldUpdate<String?>(nextCourseId),
        expandedEventIds: Set<String>.unmodifiable(nextExpanded),
        isHydrated: true,
        isRefreshing: false,
      ),
    );
  }

  void _onFeedbackCleared(
    CalendarFeedbackCleared event,
    Emitter<CalendarState> emit,
  ) => emit(state.clearedFeedback());

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    return super.close();
  }
}
