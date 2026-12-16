import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/entities/calendar_filter.dart';

enum CalendarStatus { initial, loading, loaded, error }

enum CalendarMutationKind { created, updated, deleted }

class CalendarState extends Equatable {
  final CalendarStatus status;
  final List<CalendarEvent> events;
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final bool startOnSaturday;
  final CalendarSourceFilter sourceFilter;
  final String? selectedCourseId;
  final Set<String> expandedEventIds;
  final Set<String> busyEventIds;
  final bool isHydrated;
  final bool isRefreshing;
  final bool isSubmitting;
  final CalendarMutationKind? lastMutation;
  final String? actionError;
  final String? actionErrorCode;
  final Map<String, List<String>>? fieldErrors;
  final DateTime? actionTimestamp;
  final DateTime? submitSuccessTimestamp;

  const CalendarState({
    this.status = CalendarStatus.initial,
    this.events = const <CalendarEvent>[],
    required this.focusedMonth,
    required this.selectedDate,
    this.startOnSaturday = false,
    this.sourceFilter = CalendarSourceFilter.all,
    this.selectedCourseId,
    this.expandedEventIds = const <String>{},
    this.busyEventIds = const <String>{},
    this.isHydrated = false,
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.lastMutation,
    this.actionError,
    this.actionErrorCode,
    this.fieldErrors,
    this.actionTimestamp,
    this.submitSuccessTimestamp,
  });

  factory CalendarState.initial({
    DateTime? nowOverride,
    CalendarCacheSnapshot? cached,
  }) {
    final now = (nowOverride ?? DateTime.now()).toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final month = CalendarGridHelper.clampMonth(
      DateTime(now.year, now.month, 1),
    );
    final hasSeed = cached != null;
    return CalendarState(
      status: hasSeed ? CalendarStatus.loaded : CalendarStatus.initial,
      events: hasSeed ? cached.events : const <CalendarEvent>[],
      focusedMonth: month,
      selectedDate: today,
      isHydrated: hasSeed ? cached.isHydrated : false,
    );
  }

  bool get hasVisibleContent =>
      status == CalendarStatus.loaded || events.isNotEmpty || isHydrated;

  List<CalendarCourseOption> get courseOptions =>
      extractCalendarCourseOptions(events);

  List<CalendarEvent> get filteredEvents => filterCalendarEvents(
    events,
    sourceFilter: sourceFilter,
    selectedCourseId: selectedCourseId,
  );

  CalendarState copyWith({
    CalendarStatus? status,
    List<CalendarEvent>? events,
    DateTime? focusedMonth,
    DateTime? selectedDate,
    bool? startOnSaturday,
    CalendarSourceFilter? sourceFilter,
    FieldUpdate<String?>? selectedCourseId,
    Set<String>? expandedEventIds,
    Set<String>? busyEventIds,
    bool? isHydrated,
    bool? isRefreshing,
    bool? isSubmitting,
    FieldUpdate<CalendarMutationKind?>? lastMutation,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<Map<String, List<String>>?>? fieldErrors,
    FieldUpdate<DateTime?>? actionTimestamp,
    FieldUpdate<DateTime?>? submitSuccessTimestamp,
  }) {
    return CalendarState(
      status: status ?? this.status,
      events: events ?? this.events,
      focusedMonth: focusedMonth ?? this.focusedMonth,
      selectedDate: selectedDate ?? this.selectedDate,
      startOnSaturday: startOnSaturday ?? this.startOnSaturday,
      sourceFilter: sourceFilter ?? this.sourceFilter,
      selectedCourseId: selectedCourseId != null
          ? selectedCourseId.value
          : this.selectedCourseId,
      expandedEventIds: expandedEventIds ?? this.expandedEventIds,
      busyEventIds: busyEventIds ?? this.busyEventIds,
      isHydrated: isHydrated ?? this.isHydrated,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      lastMutation: lastMutation != null
          ? lastMutation.value
          : this.lastMutation,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionErrorCode: actionErrorCode != null
          ? actionErrorCode.value
          : this.actionErrorCode,
      fieldErrors: fieldErrors != null ? fieldErrors.value : this.fieldErrors,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
      submitSuccessTimestamp: submitSuccessTimestamp != null
          ? submitSuccessTimestamp.value
          : this.submitSuccessTimestamp,
    );
  }

  CalendarState clearedFeedback() => copyWith(
    lastMutation: const FieldUpdate<CalendarMutationKind?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    fieldErrors: const FieldUpdate<Map<String, List<String>>?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
    submitSuccessTimestamp: const FieldUpdate<DateTime?>(null),
  );

  CalendarState withLoadFailure(
    Failure failure, {
    required bool isForceRefresh,
  }) {
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    if (hasVisibleContent) {
      if (!isForceRefresh && failure.isPassiveConnectivityFailure) {
        return copyWith(isRefreshing: false);
      }
      return copyWith(
        isRefreshing: false,
        lastMutation: const FieldUpdate<CalendarMutationKind?>(null),
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(errorCode),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    return copyWith(
      status: CalendarStatus.error,
      isRefreshing: false,
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  CalendarState withMutationFailure(
    Failure failure, {
    Set<String>? busyEventIds,
    bool? isSubmitting,
  }) {
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    final errors = failure is ValidationFailure ? failure.fieldErrors : null;
    return copyWith(
      busyEventIds: busyEventIds ?? this.busyEventIds,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      lastMutation: const FieldUpdate<CalendarMutationKind?>(null),
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      fieldErrors: FieldUpdate<Map<String, List<String>>?>(errors),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  @override
  List<Object?> get props => [
    status,
    events,
    focusedMonth,
    selectedDate,
    startOnSaturday,
    sourceFilter,
    selectedCourseId,
    expandedEventIds,
    busyEventIds,
    isHydrated,
    isRefreshing,
    isSubmitting,
    lastMutation,
    actionError,
    actionErrorCode,
    fieldErrors,
    actionTimestamp,
    submitSuccessTimestamp,
  ];
}
