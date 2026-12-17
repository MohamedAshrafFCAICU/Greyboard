import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_live_session.dart';

enum CourseLiveSessionsStatus { initial, loading, loaded, error }

class CourseLiveSessionsState extends Equatable {
  final String courseId;
  final CourseLiveSessionsStatus status;
  final List<CourseLiveSession> sessions;
  final bool isRefreshing;
  final bool isCreating;
  final Set<String> busySessionIds;
  final Map<String, List<LiveSessionViolation>> violationsBySession;
  final String? loadingViolationsSessionId;
  final String? violationsError;
  final String? errorMessage;
  final String? actionMessage;
  final String? actionErrorCode;
  final String? actionError;
  final Map<String, List<String>> fieldErrors;
  final int actionTimestamp;
  final bool accessRevoked;

  const CourseLiveSessionsState({
    required this.courseId,
    this.status = CourseLiveSessionsStatus.initial,
    this.sessions = const [],
    this.isRefreshing = false,
    this.isCreating = false,
    this.busySessionIds = const <String>{},
    this.violationsBySession = const <String, List<LiveSessionViolation>>{},
    this.loadingViolationsSessionId,
    this.violationsError,
    this.errorMessage,
    this.actionMessage,
    this.actionErrorCode,
    this.actionError,
    this.fieldErrors = const <String, List<String>>{},
    this.actionTimestamp = 0,
    this.accessRevoked = false,
  });

  bool get hasVisibleContent =>
      sessions.isNotEmpty || status == CourseLiveSessionsStatus.loaded;

  bool get hasActiveLiveSession => sessions.any((s) => s.isLive);

  String? firstFieldError(String key) {
    final list = fieldErrors[key];
    return (list != null && list.isNotEmpty) ? list.first : null;
  }

  CourseLiveSessionsState copyWith({
    CourseLiveSessionsStatus? status,
    List<CourseLiveSession>? sessions,
    bool? isRefreshing,
    bool? isCreating,
    Set<String>? busySessionIds,
    Map<String, List<LiveSessionViolation>>? violationsBySession,
    FieldUpdate<String?>? loadingViolationsSessionId,
    FieldUpdate<String?>? violationsError,
    FieldUpdate<String?>? errorMessage,
    FieldUpdate<String?>? actionMessage,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<String?>? actionError,
    Map<String, List<String>>? fieldErrors,
    int? actionTimestamp,
    bool? accessRevoked,
  }) {
    return CourseLiveSessionsState(
      courseId: courseId,
      status: status ?? this.status,
      sessions: sessions ?? this.sessions,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isCreating: isCreating ?? this.isCreating,
      busySessionIds: busySessionIds ?? this.busySessionIds,
      violationsBySession: violationsBySession ?? this.violationsBySession,
      loadingViolationsSessionId: loadingViolationsSessionId != null
          ? loadingViolationsSessionId.value
          : this.loadingViolationsSessionId,
      violationsError: violationsError != null
          ? violationsError.value
          : this.violationsError,
      errorMessage: errorMessage != null
          ? errorMessage.value
          : this.errorMessage,
      actionMessage: actionMessage != null
          ? actionMessage.value
          : this.actionMessage,
      actionErrorCode: actionErrorCode != null
          ? actionErrorCode.value
          : this.actionErrorCode,
      actionError: actionError != null ? actionError.value : this.actionError,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      actionTimestamp: actionTimestamp ?? this.actionTimestamp,
      accessRevoked: accessRevoked ?? this.accessRevoked,
    );
  }

  @override
  List<Object?> get props => [
    courseId,
    status,
    sessions,
    isRefreshing,
    isCreating,
    busySessionIds,
    violationsBySession,
    loadingViolationsSessionId,
    violationsError,
    errorMessage,
    actionMessage,
    actionErrorCode,
    actionError,
    fieldErrors,
    actionTimestamp,
    accessRevoked,
  ];
}
