import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_calendar_event.dart';

enum CourseCalendarStatus { initial, loading, loaded, error }

enum CourseCalendarMutationKind { created, updated, deleted }

class CourseCalendarState extends Equatable {
  final CourseCalendarStatus status;
  final List<CourseCalendarEvent> events;
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final bool startOnSaturday;
  final Set<String> expandedEventIds;
  final Set<String> busyEventIds;
  final bool isHydrated;
  final bool isRefreshing;
  final bool isSubmitting;
  final bool accessRevoked;
  final CourseCalendarMutationKind? lastMutation;
  final String? actionError;
  final String? actionErrorCode;
  final Map<String, List<String>>? fieldErrors;
  final DateTime? actionTimestamp;
  final DateTime? submitSuccessTimestamp;

  const CourseCalendarState({
    this.status = CourseCalendarStatus.initial,
    this.events = const <CourseCalendarEvent>[],
    required this.focusedMonth,
    required this.selectedDate,
    this.startOnSaturday = false,
    this.expandedEventIds = const <String>{},
    this.busyEventIds = const <String>{},
    this.isHydrated = false,
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.accessRevoked = false,
    this.lastMutation,
    this.actionError,
    this.actionErrorCode,
    this.fieldErrors,
    this.actionTimestamp,
    this.submitSuccessTimestamp,
  });

  factory CourseCalendarState.initial({
    DateTime? nowOverride,
    CourseCalendarCacheSnapshot? cached,
  }) {
    final now = (nowOverride ?? DateTime.now()).toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final month = CalendarGridHelper.clampMonth(
      DateTime(now.year, now.month, 1),
    );
    final hasSeed = cached != null;
    return CourseCalendarState(
      status: hasSeed
          ? CourseCalendarStatus.loaded
          : CourseCalendarStatus.initial,
      events: hasSeed ? cached.events : const <CourseCalendarEvent>[],
      focusedMonth: month,
      selectedDate: today,
      isHydrated: hasSeed ? cached.isHydrated : false,
    );
  }

  bool get hasVisibleContent =>
      status == CourseCalendarStatus.loaded || events.isNotEmpty || isHydrated;

  CourseCalendarState copyWith({
    CourseCalendarStatus? status,
    List<CourseCalendarEvent>? events,
    DateTime? focusedMonth,
    DateTime? selectedDate,
    bool? startOnSaturday,
    Set<String>? expandedEventIds,
    Set<String>? busyEventIds,
    bool? isHydrated,
    bool? isRefreshing,
    bool? isSubmitting,
    bool? accessRevoked,
    FieldUpdate<CourseCalendarMutationKind?>? lastMutation,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<Map<String, List<String>>?>? fieldErrors,
    FieldUpdate<DateTime?>? actionTimestamp,
    FieldUpdate<DateTime?>? submitSuccessTimestamp,
  }) {
    return CourseCalendarState(
      status: status ?? this.status,
      events: events ?? this.events,
      focusedMonth: focusedMonth ?? this.focusedMonth,
      selectedDate: selectedDate ?? this.selectedDate,
      startOnSaturday: startOnSaturday ?? this.startOnSaturday,
      expandedEventIds: expandedEventIds ?? this.expandedEventIds,
      busyEventIds: busyEventIds ?? this.busyEventIds,
      isHydrated: isHydrated ?? this.isHydrated,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      accessRevoked: accessRevoked ?? this.accessRevoked,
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

  CourseCalendarState clearedFeedback() => copyWith(
    lastMutation: const FieldUpdate<CourseCalendarMutationKind?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    fieldErrors: const FieldUpdate<Map<String, List<String>>?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
    submitSuccessTimestamp: const FieldUpdate<DateTime?>(null),
  );

  CourseCalendarState withLoadFailure(
    Failure failure, {
    required bool isForceRefresh,
  }) {
    if (failure is CourseAccessRevokedFailure) {
      return copyWith(
        isRefreshing: false,
        accessRevoked: true,
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    if (hasVisibleContent) {
      if (!isForceRefresh && failure.isPassiveConnectivityFailure) {
        return copyWith(isRefreshing: false);
      }
      return copyWith(
        isRefreshing: false,
        lastMutation: const FieldUpdate<CourseCalendarMutationKind?>(null),
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(errorCode),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    return copyWith(
      status: CourseCalendarStatus.error,
      isRefreshing: false,
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  CourseCalendarState withMutationFailure(
    Failure failure, {
    Set<String>? busyEventIds,
    bool? isSubmitting,
  }) {
    if (failure is CourseAccessRevokedFailure) {
      return copyWith(
        busyEventIds: busyEventIds ?? this.busyEventIds,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        accessRevoked: true,
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    final errors = failure is ValidationFailure ? failure.fieldErrors : null;
    return copyWith(
      busyEventIds: busyEventIds ?? this.busyEventIds,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      lastMutation: const FieldUpdate<CourseCalendarMutationKind?>(null),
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
    expandedEventIds,
    busyEventIds,
    isHydrated,
    isRefreshing,
    isSubmitting,
    accessRevoked,
    lastMutation,
    actionError,
    actionErrorCode,
    fieldErrors,
    actionTimestamp,
    submitSuccessTimestamp,
  ];
}
