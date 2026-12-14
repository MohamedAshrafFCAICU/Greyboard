import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_summary.dart';
import '../../domain/entities/join_course_result.dart';

class JoinCourseState extends Equatable {
  final List<CourseSummary> publicCourses;
  final bool isLoadingPublic;
  final bool isLoadingMorePublic;
  final String? publicCatalogError;
  final String searchQuery;
  final int currentPage;
  final bool hasNextPage;

  final bool isJoiningByCode;
  final String? joinByCodeError;

  final String? joiningCourseId;

  final JoinCourseInput? pendingStudentIdInput;
  final String? pendingStudentIdCourseName;
  final bool isSubmittingStudentId;
  final String? studentIdError;

  final CourseSummary? pendingEntryCodeCourse;
  final bool isSubmittingEntryCode;
  final String? entryCodeError;

  final JoinCourseResult? completedResult;
  final String? actionError;
  final DateTime? actionTimestamp;

  const JoinCourseState({
    this.publicCourses = const [],
    this.isLoadingPublic = false,
    this.isLoadingMorePublic = false,
    this.publicCatalogError,
    this.searchQuery = '',
    this.currentPage = 1,
    this.hasNextPage = false,
    this.isJoiningByCode = false,
    this.joinByCodeError,
    this.joiningCourseId,
    this.pendingStudentIdInput,
    this.pendingStudentIdCourseName,
    this.isSubmittingStudentId = false,
    this.studentIdError,
    this.pendingEntryCodeCourse,
    this.isSubmittingEntryCode = false,
    this.entryCodeError,
    this.completedResult,
    this.actionError,
    this.actionTimestamp,
  });

  bool get needsStudentIdPrompt => pendingStudentIdInput != null;
  bool get needsEntryCodePrompt => pendingEntryCodeCourse != null;

  JoinCourseState copyWith({
    List<CourseSummary>? publicCourses,
    bool? isLoadingPublic,
    bool? isLoadingMorePublic,
    FieldUpdate<String?>? publicCatalogError,
    String? searchQuery,
    int? currentPage,
    bool? hasNextPage,
    bool? isJoiningByCode,
    FieldUpdate<String?>? joinByCodeError,
    FieldUpdate<String?>? joiningCourseId,
    FieldUpdate<JoinCourseInput?>? pendingStudentIdInput,
    FieldUpdate<String?>? pendingStudentIdCourseName,
    bool? isSubmittingStudentId,
    FieldUpdate<String?>? studentIdError,
    FieldUpdate<CourseSummary?>? pendingEntryCodeCourse,
    bool? isSubmittingEntryCode,
    FieldUpdate<String?>? entryCodeError,
    FieldUpdate<JoinCourseResult?>? completedResult,
    FieldUpdate<String?>? actionError,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return JoinCourseState(
      publicCourses: publicCourses ?? this.publicCourses,
      isLoadingPublic: isLoadingPublic ?? this.isLoadingPublic,
      isLoadingMorePublic: isLoadingMorePublic ?? this.isLoadingMorePublic,
      publicCatalogError: publicCatalogError != null
          ? publicCatalogError.value
          : this.publicCatalogError,
      searchQuery: searchQuery ?? this.searchQuery,
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isJoiningByCode: isJoiningByCode ?? this.isJoiningByCode,
      joinByCodeError: joinByCodeError != null
          ? joinByCodeError.value
          : this.joinByCodeError,
      joiningCourseId: joiningCourseId != null
          ? joiningCourseId.value
          : this.joiningCourseId,
      pendingStudentIdInput: pendingStudentIdInput != null
          ? pendingStudentIdInput.value
          : this.pendingStudentIdInput,
      pendingStudentIdCourseName: pendingStudentIdCourseName != null
          ? pendingStudentIdCourseName.value
          : this.pendingStudentIdCourseName,
      isSubmittingStudentId:
          isSubmittingStudentId ?? this.isSubmittingStudentId,
      studentIdError: studentIdError != null
          ? studentIdError.value
          : this.studentIdError,
      pendingEntryCodeCourse: pendingEntryCodeCourse != null
          ? pendingEntryCodeCourse.value
          : this.pendingEntryCodeCourse,
      isSubmittingEntryCode:
          isSubmittingEntryCode ?? this.isSubmittingEntryCode,
      entryCodeError: entryCodeError != null
          ? entryCodeError.value
          : this.entryCodeError,
      completedResult: completedResult != null
          ? completedResult.value
          : this.completedResult,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  @override
  List<Object?> get props => [
    publicCourses,
    isLoadingPublic,
    isLoadingMorePublic,
    publicCatalogError,
    searchQuery,
    currentPage,
    hasNextPage,
    isJoiningByCode,
    joinByCodeError,
    joiningCourseId,
    pendingStudentIdInput,
    pendingStudentIdCourseName,
    isSubmittingStudentId,
    studentIdError,
    pendingEntryCodeCourse,
    isSubmittingEntryCode,
    entryCodeError,
    completedResult,
    actionError,
    actionTimestamp,
  ];
}
