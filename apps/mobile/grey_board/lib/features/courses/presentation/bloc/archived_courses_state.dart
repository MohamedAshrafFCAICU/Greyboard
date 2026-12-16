import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_summary.dart';

enum ArchivedCoursesStatus { initial, loading, loaded, error }

class ArchivedCoursesState extends Equatable {
  final ArchivedCoursesStatus status;
  final List<CourseSummary> courses;
  final String searchQuery;
  final bool isRefreshing;
  final bool isSearching;
  final Set<String> unarchivingIds;
  final String? actionMessage;
  final String? actionError;
  final String? actionErrorCode;
  final DateTime? actionTimestamp;

  const ArchivedCoursesState({
    this.status = ArchivedCoursesStatus.initial,
    this.courses = const [],
    this.searchQuery = '',
    this.isRefreshing = false,
    this.isSearching = false,
    this.unarchivingIds = const {},
    this.actionMessage,
    this.actionError,
    this.actionErrorCode,
    this.actionTimestamp,
  });

  ArchivedCoursesState copyWith({
    ArchivedCoursesStatus? status,
    List<CourseSummary>? courses,
    String? searchQuery,
    bool? isRefreshing,
    bool? isSearching,
    Set<String>? unarchivingIds,
    FieldUpdate<String?>? actionMessage,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionErrorCode,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return ArchivedCoursesState(
      status: status ?? this.status,
      courses: courses ?? this.courses,
      searchQuery: searchQuery ?? this.searchQuery,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSearching: isSearching ?? this.isSearching,
      unarchivingIds: unarchivingIds ?? this.unarchivingIds,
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

  ArchivedCoursesState clearedFeedback() {
    return copyWith(
      actionMessage: const FieldUpdate<String?>(null),
      actionError: const FieldUpdate<String?>(null),
      actionErrorCode: const FieldUpdate<String?>(null),
      actionTimestamp: const FieldUpdate<DateTime?>(null),
    );
  }

  @override
  List<Object?> get props => [
    status,
    courses,
    searchQuery,
    isRefreshing,
    isSearching,
    unarchivingIds,
    actionMessage,
    actionError,
    actionErrorCode,
    actionTimestamp,
  ];
}
