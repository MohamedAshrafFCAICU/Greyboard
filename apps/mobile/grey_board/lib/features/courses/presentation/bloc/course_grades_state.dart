import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_gradebook.dart';

enum CourseGradesStatus { initial, loading, loaded, error }

enum GradesViewMode { byStudent, byItem }

enum CourseGradesMutationKind {
  scoreAssigned,
  totalPointsUpdated,
  itemsReordered,
  externalGradesImported,
}

class CourseGradesState extends Equatable {
  final CourseGradesStatus status;
  final CourseGradebookSnapshot? snapshot;
  final GradesViewMode viewMode;
  final String searchQuery;
  final Set<String> expandedIds;
  final Set<String> busyKeys;
  final bool isRefreshing;
  final bool isSubmitting;
  final bool isExporting;
  final bool accessRevoked;
  final Uint8List? exportedBytes;
  final DateTime? exportTimestamp;
  final CourseGradesMutationKind? lastMutation;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;
  final DateTime? submitSuccessTimestamp;

  const CourseGradesState({
    this.status = CourseGradesStatus.initial,
    this.snapshot,
    this.viewMode = GradesViewMode.byStudent,
    this.searchQuery = '',
    this.expandedIds = const <String>{},
    this.busyKeys = const <String>{},
    this.isRefreshing = false,
    this.isSubmitting = false,
    this.isExporting = false,
    this.accessRevoked = false,
    this.exportedBytes,
    this.exportTimestamp,
    this.lastMutation,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
    this.submitSuccessTimestamp,
  });

  bool get hasVisibleContent => snapshot != null;

  bool get isStudentView => snapshot?.isStudentView ?? false;

  List<GradeItem> get gradeItems => snapshot?.gradeItems ?? const <GradeItem>[];

  List<StudentGradeRow> get students =>
      snapshot?.students ?? const <StudentGradeRow>[];

  double get totalMaxPoints => snapshot?.totalMaxPoints ?? 0.0;

  int get badgeCount => snapshot?.badgeCount ?? 0;

  CourseGradesState copyWith({
    CourseGradesStatus? status,
    FieldUpdate<CourseGradebookSnapshot?>? snapshot,
    GradesViewMode? viewMode,
    String? searchQuery,
    Set<String>? expandedIds,
    Set<String>? busyKeys,
    bool? isRefreshing,
    bool? isSubmitting,
    bool? isExporting,
    bool? accessRevoked,
    FieldUpdate<Uint8List?>? exportedBytes,
    FieldUpdate<DateTime?>? exportTimestamp,
    FieldUpdate<CourseGradesMutationKind?>? lastMutation,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
    FieldUpdate<DateTime?>? submitSuccessTimestamp,
  }) {
    return CourseGradesState(
      status: status ?? this.status,
      snapshot: snapshot != null ? snapshot.value : this.snapshot,
      viewMode: viewMode ?? this.viewMode,
      searchQuery: searchQuery ?? this.searchQuery,
      expandedIds: expandedIds ?? this.expandedIds,
      busyKeys: busyKeys ?? this.busyKeys,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isExporting: isExporting ?? this.isExporting,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      exportedBytes: exportedBytes != null
          ? exportedBytes.value
          : this.exportedBytes,
      exportTimestamp: exportTimestamp != null
          ? exportTimestamp.value
          : this.exportTimestamp,
      lastMutation: lastMutation != null
          ? lastMutation.value
          : this.lastMutation,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionErrorCode: actionErrorCode != null
          ? actionErrorCode.value
          : this.actionErrorCode,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
      submitSuccessTimestamp: submitSuccessTimestamp != null
          ? submitSuccessTimestamp.value
          : this.submitSuccessTimestamp,
    );
  }

  CourseGradesState clearedFeedback() => copyWith(
    lastMutation: const FieldUpdate<CourseGradesMutationKind?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
    submitSuccessTimestamp: const FieldUpdate<DateTime?>(null),
  );

  CourseGradesState withLoadFailure(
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
        lastMutation: const FieldUpdate<CourseGradesMutationKind?>(null),
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(errorCode),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    return copyWith(
      status: CourseGradesStatus.error,
      isRefreshing: false,
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  CourseGradesState withMutationFailure(
    Failure failure, {
    Set<String>? busyKeys,
    bool? isSubmitting,
    bool? isExporting,
  }) {
    if (failure is CourseAccessRevokedFailure) {
      return copyWith(
        busyKeys: busyKeys,
        isSubmitting: isSubmitting,
        isExporting: isExporting,
        accessRevoked: true,
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    return copyWith(
      busyKeys: busyKeys,
      isSubmitting: isSubmitting,
      isExporting: isExporting,
      lastMutation: const FieldUpdate<CourseGradesMutationKind?>(null),
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  @override
  List<Object?> get props => [
    status,
    snapshot,
    viewMode,
    searchQuery,
    expandedIds,
    busyKeys,
    isRefreshing,
    isSubmitting,
    isExporting,
    accessRevoked,
    exportedBytes,
    exportTimestamp,
    lastMutation,
    actionError,
    actionErrorCode,
    actionTimestamp,
    submitSuccessTimestamp,
  ];
}
