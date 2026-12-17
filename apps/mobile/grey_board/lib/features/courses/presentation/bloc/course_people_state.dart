import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_member.dart';

enum CoursePeopleStatus { initial, loading, loaded, error }

enum CoursePeopleSegment { members, requests }

enum CoursePeopleMutationKind {
  accepted,
  rejected,
  bulkResponded,
  promoted,
  removed,
  deviceReset,
}

class CoursePeopleState extends Equatable {
  final CoursePeopleStatus status;
  final CoursePeopleSnapshot? snapshot;
  final CoursePeopleSegment activeSegment;
  final String searchQuery;
  final bool instructorsExpanded;
  final bool studentsExpanded;
  final bool isSelectionMode;
  final Set<String> selectedUserIds;
  final Set<String> busyUserIds;
  final bool isRefreshing;
  final bool isBulkSubmitting;
  final bool accessRevoked;
  final CoursePeopleMutationKind? lastMutation;
  final BulkEnrollmentRespondResult? lastBulkResult;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;

  const CoursePeopleState({
    this.status = CoursePeopleStatus.initial,
    this.snapshot,
    this.activeSegment = CoursePeopleSegment.members,
    this.searchQuery = '',
    this.instructorsExpanded = true,
    this.studentsExpanded = true,
    this.isSelectionMode = false,
    this.selectedUserIds = const <String>{},
    this.busyUserIds = const <String>{},
    this.isRefreshing = false,
    this.isBulkSubmitting = false,
    this.accessRevoked = false,
    this.lastMutation,
    this.lastBulkResult,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
  });

  bool get hasVisibleContent => snapshot != null;

  int get numberOfStudents => snapshot?.numberOfStudents ?? 0;

  List<CourseMember> get instructors =>
      snapshot?.instructors ?? const <CourseMember>[];

  List<CourseMember> get students =>
      snapshot?.students ?? const <CourseMember>[];

  List<WaitingListRequest> get pendingRequests =>
      snapshot?.pendingRequests ?? const <WaitingListRequest>[];

  CoursePeopleState copyWith({
    CoursePeopleStatus? status,
    FieldUpdate<CoursePeopleSnapshot?>? snapshot,
    CoursePeopleSegment? activeSegment,
    String? searchQuery,
    bool? instructorsExpanded,
    bool? studentsExpanded,
    bool? isSelectionMode,
    Set<String>? selectedUserIds,
    Set<String>? busyUserIds,
    bool? isRefreshing,
    bool? isBulkSubmitting,
    bool? accessRevoked,
    FieldUpdate<CoursePeopleMutationKind?>? lastMutation,
    FieldUpdate<BulkEnrollmentRespondResult?>? lastBulkResult,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return CoursePeopleState(
      status: status ?? this.status,
      snapshot: snapshot != null ? snapshot.value : this.snapshot,
      activeSegment: activeSegment ?? this.activeSegment,
      searchQuery: searchQuery ?? this.searchQuery,
      instructorsExpanded: instructorsExpanded ?? this.instructorsExpanded,
      studentsExpanded: studentsExpanded ?? this.studentsExpanded,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedUserIds: selectedUserIds ?? this.selectedUserIds,
      busyUserIds: busyUserIds ?? this.busyUserIds,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isBulkSubmitting: isBulkSubmitting ?? this.isBulkSubmitting,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      lastMutation: lastMutation != null
          ? lastMutation.value
          : this.lastMutation,
      lastBulkResult: lastBulkResult != null
          ? lastBulkResult.value
          : this.lastBulkResult,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionErrorCode: actionErrorCode != null
          ? actionErrorCode.value
          : this.actionErrorCode,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  CoursePeopleState clearedFeedback() => copyWith(
    lastMutation: const FieldUpdate<CoursePeopleMutationKind?>(null),
    lastBulkResult: const FieldUpdate<BulkEnrollmentRespondResult?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
  );

  CoursePeopleState withLoadFailure(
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
        lastMutation: const FieldUpdate<CoursePeopleMutationKind?>(null),
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(errorCode),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    return copyWith(
      status: CoursePeopleStatus.error,
      isRefreshing: false,
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  CoursePeopleState withMutationFailure(
    Failure failure, {
    Set<String>? busyUserIds,
    bool? isBulkSubmitting,
  }) {
    if (failure is CourseAccessRevokedFailure) {
      return copyWith(
        busyUserIds: busyUserIds ?? this.busyUserIds,
        isBulkSubmitting: isBulkSubmitting ?? this.isBulkSubmitting,
        accessRevoked: true,
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    return copyWith(
      busyUserIds: busyUserIds ?? this.busyUserIds,
      isBulkSubmitting: isBulkSubmitting ?? this.isBulkSubmitting,
      lastMutation: const FieldUpdate<CoursePeopleMutationKind?>(null),
      lastBulkResult: const FieldUpdate<BulkEnrollmentRespondResult?>(null),
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  static Set<String> pruneSelection(
    Set<String> selected,
    List<WaitingListRequest> pending,
  ) {
    if (selected.isEmpty) return const <String>{};
    final validIds = pending.map((r) => r.userId).toSet();
    final remaining = selected.where(validIds.contains).toSet();
    return remaining.isEmpty
        ? const <String>{}
        : Set<String>.unmodifiable(remaining);
  }

  @override
  List<Object?> get props => [
    status,
    snapshot,
    activeSegment,
    searchQuery,
    instructorsExpanded,
    studentsExpanded,
    isSelectionMode,
    selectedUserIds,
    busyUserIds,
    isRefreshing,
    isBulkSubmitting,
    accessRevoked,
    lastMutation,
    lastBulkResult,
    actionError,
    actionErrorCode,
    actionTimestamp,
  ];
}
