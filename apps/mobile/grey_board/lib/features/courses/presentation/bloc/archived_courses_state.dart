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
  final String? actionError;
  final DateTime? actionTimestamp;

  const ArchivedCoursesState({
    this.status = ArchivedCoursesStatus.initial,
    this.courses = const [],
    this.searchQuery = '',
    this.isRefreshing = false,
    this.isSearching = false,
    this.actionError,
    this.actionTimestamp,
  });

  ArchivedCoursesState copyWith({
    ArchivedCoursesStatus? status,
    List<CourseSummary>? courses,
    String? searchQuery,
    bool? isRefreshing,
    bool? isSearching,
    FieldUpdate<String?>? actionError,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return ArchivedCoursesState(
      status: status ?? this.status,
      courses: courses ?? this.courses,
      searchQuery: searchQuery ?? this.searchQuery,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSearching: isSearching ?? this.isSearching,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  ArchivedCoursesState clearedFeedback() {
    return copyWith(
      actionError: const FieldUpdate<String?>(null),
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
    actionError,
    actionTimestamp,
  ];
}
