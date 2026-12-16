import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_workspace_tab.dart';

enum CourseWorkspaceStatus { initial, loading, loaded, error }

class CourseWorkspaceState extends Equatable {
  final CourseWorkspaceStatus status;
  final CourseDetail? course;
  final CourseWorkspaceTab activeTab;
  final bool isRefreshing;
  final bool isLeaving;
  final bool isArchiving;
  final bool didLeave;
  final bool accessRevoked;
  final String? actionMessage;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;

  const CourseWorkspaceState({
    this.status = CourseWorkspaceStatus.initial,
    this.course,
    this.activeTab = CourseWorkspaceTab.announcements,
    this.isRefreshing = false,
    this.isLeaving = false,
    this.isArchiving = false,
    this.didLeave = false,
    this.accessRevoked = false,
    this.actionMessage,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
  });

  bool get hasCourse => course != null;

  CourseWorkspaceState copyWith({
    CourseWorkspaceStatus? status,
    FieldUpdate<CourseDetail?>? course,
    CourseWorkspaceTab? activeTab,
    bool? isRefreshing,
    bool? isLeaving,
    bool? isArchiving,
    bool? didLeave,
    bool? accessRevoked,
    FieldUpdate<String?>? actionMessage,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return CourseWorkspaceState(
      status: status ?? this.status,
      course: course != null ? course.value : this.course,
      activeTab: activeTab ?? this.activeTab,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLeaving: isLeaving ?? this.isLeaving,
      isArchiving: isArchiving ?? this.isArchiving,
      didLeave: didLeave ?? this.didLeave,
      accessRevoked: accessRevoked ?? this.accessRevoked,
      actionMessage: actionMessage != null
          ? actionMessage.value
          : this.actionMessage,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionErrorCode: actionErrorCode != null
          ? actionErrorCode.value
          : this.actionErrorCode,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  CourseWorkspaceState clearedFeedback() => copyWith(
    actionMessage: const FieldUpdate<String?>(null),
    actionError: const FieldUpdate<String?>(null),
    actionErrorCode: const FieldUpdate<String?>(null),
    actionTimestamp: const FieldUpdate<DateTime?>(null),
  );

  @override
  List<Object?> get props => [
    status,
    course,
    activeTab,
    isRefreshing,
    isLeaving,
    isArchiving,
    didLeave,
    accessRevoked,
    actionMessage,
    actionError,
    actionErrorCode,
    actionTimestamp,
  ];
}
