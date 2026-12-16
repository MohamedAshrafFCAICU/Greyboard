import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../data/datasources/course_assignments_remote_data_source.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_assignment_inputs.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/repositories/i_course_assignments_repository.dart';
import '../../domain/repositories/i_course_repository.dart';
import '../../domain/usecases/get_assignment_detail_usecase.dart';
import '../../domain/usecases/get_assignment_submissions_usecase.dart';
import '../../domain/usecases/get_course_detail_usecase.dart';
import '../../domain/usecases/get_instructor_submission_detail_usecase.dart';
import '../../domain/usecases/get_plagiarism_report_usecase.dart';
import '../../domain/usecases/grade_assignment_submission_usecase.dart';
import '../../domain/usecases/publish_assignment_grades_usecase.dart';
import '../../domain/usecases/update_plagiarism_status_usecase.dart';
import 'assignment_submissions_event.dart';
import 'assignment_submissions_state.dart';

part 'assignment_submissions_bloc_handlers.dart';

class AssignmentSubmissionsBlocParams {
  final String courseId;
  final String assignmentId;
  final CourseDetail? initialCourse;
  final CourseAssignment? initialAssignment;

  const AssignmentSubmissionsBlocParams({
    required this.courseId,
    required this.assignmentId,
    this.initialCourse,
    this.initialAssignment,
  });
}

class AssignmentSubmissionsBloc
    extends Bloc<AssignmentSubmissionsEvent, AssignmentSubmissionsState> {
  final String courseId;
  final String assignmentId;
  final ICourseRepository courseRepository;
  final ICourseAssignmentsRepository assignmentsRepository;
  final GetCourseDetailUseCase getCourseDetailUseCase;
  final GetAssignmentDetailUseCase getAssignmentDetailUseCase;
  final GetAssignmentSubmissionsUseCase getAssignmentSubmissionsUseCase;
  final GetInstructorSubmissionDetailUseCase
  getInstructorSubmissionDetailUseCase;
  final GradeAssignmentSubmissionUseCase gradeSubmissionUseCase;
  final PublishAssignmentGradesUseCase publishGradesUseCase;
  final GetPlagiarismReportUseCase getPlagiarismReportUseCase;
  final UpdatePlagiarismStatusUseCase updatePlagiarismStatusUseCase;

  int _loadSeq = 0;
  StreamSubscription<CourseAssignmentsCacheUpdate>? _updatesSub;
  StreamSubscription<String>? _removedSub;

  AssignmentSubmissionsBloc({
    required this.courseId,
    required this.assignmentId,
    required this.courseRepository,
    required this.assignmentsRepository,
    required this.getCourseDetailUseCase,
    required this.getAssignmentDetailUseCase,
    required this.getAssignmentSubmissionsUseCase,
    required this.getInstructorSubmissionDetailUseCase,
    required this.gradeSubmissionUseCase,
    required this.publishGradesUseCase,
    required this.getPlagiarismReportUseCase,
    required this.updatePlagiarismStatusUseCase,
    CourseDetail? initialCourse,
    CourseAssignment? initialAssignment,
  }) : super(
         _seedInitialState(
           courseId: courseId,
           assignmentId: assignmentId,
           courseRepository: courseRepository,
           assignmentsRepository: assignmentsRepository,
           initialCourse: initialCourse,
           initialAssignment: initialAssignment,
         ),
       ) {
    on<AssignmentSubmissionsStarted>(_onStarted);
    on<AssignmentSubmissionsSearchChanged>(_onSearchChanged);
    on<AssignmentSubmissionsFilterChanged>(_onFilterChanged);
    on<AssignmentSubmissionDetailRequested>(_handleDetailRequested);
    on<AssignmentSubmissionDetailCleared>(_onDetailCleared);
    on<AssignmentSubmissionGradeSubmitted>(_handleGradeSubmitted);
    on<AssignmentGradesPublishRequested>(_handlePublishRequested);
    on<AssignmentPlagiarismReportRequested>(_handlePlagiarismReportRequested);
    on<AssignmentPlagiarismReportCleared>(_onReportCleared);
    on<AssignmentPlagiarismStatusToggled>(_handlePlagiarismStatusToggled);
    on<AssignmentSubmissionsSyncedFromStream>(_onSyncedFromStream);
    on<AssignmentSubmissionsCourseRemovedFromStream>(_onCourseRemoved);
    on<AssignmentSubmissionsFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = assignmentsRepository.assignmentsUpdates.listen((update) {
      if (update.courseId == courseId.trim()) {
        final match = update.assignments.firstWhereOrNull(
          (a) => a.id == assignmentId.trim(),
        );
        add(AssignmentSubmissionsSyncedFromStream(match));
      }
    });
    _removedSub = assignmentsRepository.courseRemovedEvents.listen((id) {
      if (id == courseId.trim()) {
        add(const AssignmentSubmissionsCourseRemovedFromStream());
      }
    });
  }

  static AssignmentSubmissionsState _seedInitialState({
    required String courseId,
    required String assignmentId,
    required ICourseRepository courseRepository,
    required ICourseAssignmentsRepository assignmentsRepository,
    CourseDetail? initialCourse,
    CourseAssignment? initialAssignment,
  }) {
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    final cachedCourse =
        initialCourse ?? courseRepository.getCachedCourseDetailSync(cId);
    final cachedAssignment =
        initialAssignment ??
        assignmentsRepository
            .getCachedAssignmentsSync(cId)
            ?.assignments
            .firstWhereOrNull((a) => a.id == aId);
    final cachedSubmissions = assignmentsRepository
        .getCachedAssignmentSubmissionsSync(cId, aId);
    return AssignmentSubmissionsState(
      status: cachedSubmissions != null
          ? AssignmentSubmissionsStatus.loaded
          : AssignmentSubmissionsStatus.initial,
      course: cachedCourse,
      assignment: cachedAssignment,
      submissions: cachedSubmissions ?? const <AssignmentSubmissionListItem>[],
    );
  }

  Future<void> _onStarted(
    AssignmentSubmissionsStarted event,
    Emitter<AssignmentSubmissionsState> emit,
  ) async {
    final cachedCourse = state.course;
    if (cachedCourse != null && !cachedCourse.isInstructorOrCreator) {
      emit(
        state.copyWith(
          nonInstructorForbidden: true,
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }

    final seq = ++_loadSeq;
    final hasLoaded = state.hasLoadedList;
    if (hasLoaded) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(
        state.clearedFeedback().copyWith(
          status: AssignmentSubmissionsStatus.loading,
        ),
      );
    }

    final courseFuture = cachedCourse == null
        ? getCourseDetailUseCase(courseId)
        : Future.value(null);
    final assignmentFuture = (state.assignment == null || event.forceRefresh)
        ? getAssignmentDetailUseCase(courseId, assignmentId)
        : Future.value(null);
    final submissionsFuture = getAssignmentSubmissionsUseCase(
      courseId,
      assignmentId,
      forceRefresh: event.forceRefresh,
    );

    final courseRes = await courseFuture;
    final assignmentRes = await assignmentFuture;
    final submissionsRes = await submissionsFuture;
    if (seq != _loadSeq) return;

    var nextCourse = state.course;
    if (courseRes != null) {
      final failed = courseRes.fold((f) => f, (c) {
        nextCourse = c;
        return null;
      });
      if (failed is CourseAccessRevokedFailure) {
        _emitRevoked(emit, failed.message);
        return;
      }
    }

    if (nextCourse != null && !nextCourse!.isInstructorOrCreator) {
      emit(
        state.copyWith(
          isRefreshing: false,
          course: FieldUpdate<CourseDetail?>(nextCourse),
          nonInstructorForbidden: true,
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
      return;
    }

    var nextAssignment = state.assignment;
    assignmentRes?.fold((_) {}, (a) {
      final wasPublished = nextAssignment?.isPublishedLocally ?? false;
      nextAssignment = a.copyWith(
        isPublishedLocally: a.isPublishedLocally || wasPublished,
      );
    });

    submissionsRes.fold(
      (failure) {
        emit(
          state.copyWith(
            course: FieldUpdate<CourseDetail?>(nextCourse),
            assignment: FieldUpdate<CourseAssignment?>(nextAssignment),
            isRefreshing: false,
            status: hasLoaded
                ? AssignmentSubmissionsStatus.loaded
                : AssignmentSubmissionsStatus.error,
          ),
        );
        _handleActionFailure(emit, failure);
      },
      (items) {
        final sorted = List<AssignmentSubmissionListItem>.of(items)
          ..sort((a, b) => b.submissionDate.compareTo(a.submissionDate));
        emit(
          state.copyWith(
            status: AssignmentSubmissionsStatus.loaded,
            course: FieldUpdate<CourseDetail?>(nextCourse),
            assignment: FieldUpdate<CourseAssignment?>(nextAssignment),
            submissions: List<AssignmentSubmissionListItem>.unmodifiable(
              sorted,
            ),
            isRefreshing: false,
          ),
        );
      },
    );
  }

  void _onSearchChanged(
    AssignmentSubmissionsSearchChanged event,
    Emitter<AssignmentSubmissionsState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(
    AssignmentSubmissionsFilterChanged event,
    Emitter<AssignmentSubmissionsState> emit,
  ) {
    if (state.filter == event.filter) return;
    emit(state.copyWith(filter: event.filter));
  }

  void _onDetailCleared(
    AssignmentSubmissionDetailCleared event,
    Emitter<AssignmentSubmissionsState> emit,
  ) {
    emit(
      state.copyWith(
        isLoadingDetail: false,
        selectedDetail: const FieldUpdate<InstructorSubmissionDetail?>(null),
        detailError: const FieldUpdate<String?>(null),
      ),
    );
  }

  void _onReportCleared(
    AssignmentPlagiarismReportCleared event,
    Emitter<AssignmentSubmissionsState> emit,
  ) {
    emit(
      state.copyWith(
        isLoadingReport: false,
        reportNotReady: false,
        plagiarismReport: const FieldUpdate<PlagiarismReport?>(null),
        reportError: const FieldUpdate<String?>(null),
      ),
    );
  }

  void _onSyncedFromStream(
    AssignmentSubmissionsSyncedFromStream event,
    Emitter<AssignmentSubmissionsState> emit,
  ) {
    if (event.updatedAssignment != null) {
      emit(
        state.copyWith(
          assignment: FieldUpdate<CourseAssignment?>(event.updatedAssignment),
        ),
      );
    }
  }

  void _onCourseRemoved(
    AssignmentSubmissionsCourseRemovedFromStream event,
    Emitter<AssignmentSubmissionsState> emit,
  ) {
    _emitRevoked(emit, '');
  }

  void _onFeedbackCleared(
    AssignmentSubmissionsFeedbackCleared event,
    Emitter<AssignmentSubmissionsState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _removedSub?.cancel();
    return super.close();
  }
}
