import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_summary.dart';

enum CoursesStatus { initial, loading, loaded, error }

class CoursesState extends Equatable {
  final CoursesStatus status;
  final List<CourseSummary> courses;
  final String searchQuery;
  final bool isRefreshing;
  final bool isSearching;
  final String? actionError;
  final String? actionMessage;
  final DateTime? actionTimestamp;

  const CoursesState({
    this.status = CoursesStatus.initial,
    this.courses = const [],
    this.searchQuery = '',
    this.isRefreshing = false,
    this.isSearching = false,
    this.actionError,
    this.actionMessage,
    this.actionTimestamp,
  });

  bool get hasCourses => courses.isNotEmpty;

  CoursesState copyWith({
    CoursesStatus? status,
    List<CourseSummary>? courses,
    String? searchQuery,
    bool? isRefreshing,
    bool? isSearching,
    FieldUpdate<String?>? actionError,
    FieldUpdate<String?>? actionMessage,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return CoursesState(
      status: status ?? this.status,
      courses: courses ?? this.courses,
      searchQuery: searchQuery ?? this.searchQuery,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSearching: isSearching ?? this.isSearching,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionMessage: actionMessage != null
          ? actionMessage.value
          : this.actionMessage,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  CoursesState clearedFeedback() {
    return copyWith(
      actionError: const FieldUpdate<String?>(null),
      actionMessage: const FieldUpdate<String?>(null),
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
    actionMessage,
    actionTimestamp,
  ];
}
