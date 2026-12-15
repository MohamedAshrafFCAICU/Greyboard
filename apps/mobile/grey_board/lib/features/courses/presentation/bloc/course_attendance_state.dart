import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_attendance.dart';

enum CourseAttendanceStatus { initial, loading, loaded, error }

enum CourseAttendanceMutationKind {
  qrGenerated,
  studentAdded,
  scanRemoved,
  topicDeleted,
  gradesPublished,
  checkedIn,
}

class CourseAttendanceState extends Equatable {
  final CourseAttendanceStatus status;
  final CourseAttendanceSnapshot? snapshot;
  final Set<String> expandedTopicIds;
  final Set<String> busyTopicIds;
  final Set<String> busyScanIds;
  final bool isRefreshing;
  final bool isGeneratingQr;
  final bool isAddingStudent;
  final bool isCheckingIn;
  final bool accessRevoked;
  final GeneratedAttendanceQr? activeQr;
  final DateTime? qrDisplayEpoch;
  final CourseAttendanceMutationKind? lastMutation;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;

  const CourseAttendanceState({
    this.status = CourseAttendanceStatus.initial,
    this.snapshot,
    this.expandedTopicIds = const <String>{},
    this.busyTopicIds = const <String>{},
    this.busyScanIds = const <String>{},
    this.isRefreshing = false,
    this.isGeneratingQr = false,
    this.isAddingStudent = false,
    this.isCheckingIn = false,
    this.accessRevoked = false,
    this.activeQr,
    this.qrDisplayEpoch,
    this.lastMutation,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
  });

  bool get hasVisibleContent => snapshot != null;

  bool get isStudentView => snapshot?.isStudentView ?? false;

  List<AttendanceTopic> get topics =>
      snapshot?.topics ?? const <AttendanceTopic>[];

  List<StudentAttendanceRecord> get studentRecords =>
      snapshot?.studentRecords ?? const <StudentAttendanceRecord>[];

  int get badgeCount => snapshot?.badgeCount ?? 0;

  CourseAttendanceState copyWith({
    CourseAttendanceStatus? status,
    FieldUpdate<CourseAttendanceSnapshot?>? snapshot,
    Set<String>? expandedTopicIds,
    Set<String>? busyTopicIds,
    Set<String>? busyScanIds,
    bool? isRefreshing,
    bool? isGeneratingQr,
    bool? isAddingStudent,
    bool? isCheckingIn,
    bool? accessRevoked,
    FieldUpdate<GeneratedAttendanceQr?>? activeQr,
    FieldUpdate<DateTime?>? qrDisplayEpoch,
    FieldUpdate<CourseAttendanceMutationKind?>? lastMutation,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return CourseAttendanceState(
      status: status ?? this.status,
      snapshot: snapshot != null ? snapshot.value : this.snapshot,
      expandedTopicIds: expandedTopicIds ?? this.expandedTopicIds,
      busyTopicIds: busyTopicIds ?? this.busyTopicIds,
      busyScanIds: busyScanIds ?? this.busyScanIds,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isGeneratingQr: isGeneratingQr ?? this.isGeneratingQr,
      isAddingStudent: isAddingStudent ?? this.isAddingStudent,
      isCheckingIn: isCheckingIn ?? this.isCheckingIn,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      activeQr: activeQr != null ? activeQr.value : this.activeQr,
      qrDisplayEpoch: qrDisplayEpoch != null
          ? qrDisplayEpoch.value
          : this.qrDisplayEpoch,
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
    );
  }

  CourseAttendanceState clearedFeedback() => copyWith(
    lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
  );

  CourseAttendanceState withLoadFailure(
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
        lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(null),
        actionError: FieldUpdate<String?>(failure.message),
        actionErrorCode: FieldUpdate<String?>(errorCode),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    return copyWith(
      status: CourseAttendanceStatus.error,
      isRefreshing: false,
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  CourseAttendanceState withMutationFailure(
    Failure failure, {
    Set<String>? busyTopicIds,
    Set<String>? busyScanIds,
    bool? isGeneratingQr,
    bool? isAddingStudent,
    bool? isCheckingIn,
  }) {
    if (failure is CourseAccessRevokedFailure) {
      return copyWith(
        busyTopicIds: busyTopicIds ?? this.busyTopicIds,
        busyScanIds: busyScanIds ?? this.busyScanIds,
        isGeneratingQr: isGeneratingQr ?? this.isGeneratingQr,
        isAddingStudent: isAddingStudent ?? this.isAddingStudent,
        isCheckingIn: isCheckingIn ?? this.isCheckingIn,
        accessRevoked: true,
        actionError: FieldUpdate<String?>(failure.message),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      );
    }
    final errorCode = failure is ServerFailure ? failure.errorCode : null;
    return copyWith(
      busyTopicIds: busyTopicIds ?? this.busyTopicIds,
      busyScanIds: busyScanIds ?? this.busyScanIds,
      isGeneratingQr: isGeneratingQr ?? this.isGeneratingQr,
      isAddingStudent: isAddingStudent ?? this.isAddingStudent,
      isCheckingIn: isCheckingIn ?? this.isCheckingIn,
      lastMutation: const FieldUpdate<CourseAttendanceMutationKind?>(null),
      actionError: FieldUpdate<String?>(failure.message),
      actionErrorCode: FieldUpdate<String?>(errorCode),
      actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
    );
  }

  @override
  List<Object?> get props => [
    status,
    snapshot,
    expandedTopicIds,
    busyTopicIds,
    busyScanIds,
    isRefreshing,
    isGeneratingQr,
    isAddingStudent,
    isCheckingIn,
    accessRevoked,
    activeQr,
    qrDisplayEpoch,
    lastMutation,
    actionError,
    actionErrorCode,
    actionTimestamp,
  ];
}
