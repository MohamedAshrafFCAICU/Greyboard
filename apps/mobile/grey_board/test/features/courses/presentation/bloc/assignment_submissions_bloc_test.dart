import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/data/datasources/course_assignments_remote_data_source.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_assignments_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_assignment_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_assignment_submissions_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_instructor_submission_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_plagiarism_report_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/grade_assignment_submission_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/publish_assignment_grades_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_plagiarism_status_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/assignment_submissions_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/assignment_submissions_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/assignment_submissions_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockAssignmentsRepository extends Mock
    implements ICourseAssignmentsRepository {}

void main() {
  late _MockCourseRepository courseRepo;
  late _MockAssignmentsRepository assignmentsRepo;
  late StreamController<CourseAssignmentsCacheUpdate> updatesController;
  late StreamController<String> removedController;

  const instructorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    generatedCode: 'ALG2026',
    numberOfStudentsEnrolled: 10,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.instructor,
  );

  const studentCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    generatedCode: 'ALG2026',
    numberOfStudentsEnrolled: 10,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.student,
  );

  final pastAssignment = CourseAssignment(
    id: 'a1',
    courseId: 'c1',
    title: 'DP Lab',
    maxPoints: 100,
    dueDate: DateTime.utc(2020, 1, 1),
    status: AssignmentStatus.launched,
    allowLateSubmission: false,
    checkPlagiarism: true,
    isAutoGraded: false,
    attachmentCount: 0,
    submissionCount: 2,
    createdOn: DateTime.utc(2019, 12, 1),
  );

  final futureAssignment = pastAssignment.copyWith(
    dueDate: DateTime.utc(2099, 1, 1),
  );

  final sub1 = AssignmentSubmissionListItem(
    submissionId: 'sub-1',
    studentUserId: 'u1',
    studentName: 'Sara Hassan',
    studentIdInCourse: '202301',
    submissionDate: DateTime.utc(2026, 12, 2, 10),
    isCheated: true,
    grade: 90,
    gradingStatus: GradingStatus.graded,
  );

  final sub2 = AssignmentSubmissionListItem(
    submissionId: 'sub-2',
    studentUserId: 'u2',
    studentName: 'Omar Tarek',
    studentIdInCourse: '202302',
    submissionDate: DateTime.utc(2026, 12, 3, 12),
    isCheated: false,
    grade: null,
    gradingStatus: GradingStatus.pending,
  );

  setUpAll(() {
    registerFallbackValue(
      const GradeAssignmentSubmissionInput(
        courseId: 'c1',
        assignmentId: 'a1',
        submissionId: 'sub-1',
        score: 80,
      ),
    );
    registerFallbackValue(
      const UpdatePlagiarismStatusInput(
        courseId: 'c1',
        assignmentId: 'a1',
        submissionId: 'sub-1',
        isCheated: false,
      ),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepository();
    assignmentsRepo = _MockAssignmentsRepository();
    updatesController =
        StreamController<CourseAssignmentsCacheUpdate>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => assignmentsRepo.assignmentsUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => assignmentsRepo.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
    when(() => courseRepo.getCachedCourseDetailSync('c1')).thenReturn(null);
    when(() => assignmentsRepo.getCachedAssignmentsSync('c1')).thenReturn(null);
    when(() => assignmentsRepo.getCachedAssignmentSubmissionsSync('c1', 'a1'))
        .thenReturn(null);
    when(
      () => assignmentsRepo.getCachedSubmissionDetailSync(any(), any(), any()),
    ).thenReturn(null);
    when(
      () => assignmentsRepo.getCachedPlagiarismReportSync(any(), any(), any()),
    ).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  AssignmentSubmissionsBloc buildBloc({
    CourseDetail? initialCourse,
    CourseAssignment? initialAssignment,
  }) => AssignmentSubmissionsBloc(
    courseId: 'c1',
    assignmentId: 'a1',
    courseRepository: courseRepo,
    assignmentsRepository: assignmentsRepo,
    getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
    getAssignmentDetailUseCase: GetAssignmentDetailUseCase(assignmentsRepo),
    getAssignmentSubmissionsUseCase: GetAssignmentSubmissionsUseCase(
      assignmentsRepo,
    ),
    getInstructorSubmissionDetailUseCase: GetInstructorSubmissionDetailUseCase(
      assignmentsRepo,
    ),
    gradeSubmissionUseCase: GradeAssignmentSubmissionUseCase(assignmentsRepo),
    publishGradesUseCase: PublishAssignmentGradesUseCase(assignmentsRepo),
    getPlagiarismReportUseCase: GetPlagiarismReportUseCase(assignmentsRepo),
    updatePlagiarismStatusUseCase: UpdatePlagiarismStatusUseCase(
      assignmentsRepo,
    ),
    initialCourse: initialCourse,
    initialAssignment: initialAssignment,
  );

  test('0ms seeds from extras, loads list, filters/searches, grades inline, and publishes', () async {
    when(() => assignmentsRepo.getAssignmentSubmissions('c1', 'a1'))
        .thenAnswer((_) async => Right([sub1, sub2]));
    when(() => assignmentsRepo.gradeSubmission(any()))
        .thenAnswer((_) async => const Right(unit));
    when(() => assignmentsRepo.publishGrades('c1', 'a1'))
        .thenAnswer((_) async => const Right(unit));

    final bloc = buildBloc(
      initialCourse: instructorCourse,
      initialAssignment: pastAssignment,
    );
    addTearDown(bloc.close);

    expect(bloc.state.course, instructorCourse);
    expect(bloc.state.assignment, pastAssignment);
    expect(bloc.state.isDeadlinePassed, isTrue);

    bloc.add(const AssignmentSubmissionsStarted());
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.status, AssignmentSubmissionsStatus.loaded);
    expect(bloc.state.submittedCount, 2);
    expect(bloc.state.gradedCount, 1);
    expect(bloc.state.pendingCount, 1);

    bloc.add(
      const AssignmentSubmissionsFilterChanged(SubmissionFilter.pending),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.filteredSubmissions, [sub2]);

    bloc.add(const AssignmentSubmissionsFilterChanged(SubmissionFilter.all));
    bloc.add(const AssignmentSubmissionsSearchChanged('sara'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.filteredSubmissions, [sub1]);

    // Grade sub2 -> patches list in place & clears filter/search separately
    bloc.add(const AssignmentSubmissionsSearchChanged(''));
    bloc.add(
      const AssignmentSubmissionGradeSubmitted(
        submissionId: 'sub-2',
        score: 95,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.gradeSaveSuccess, isTrue);
    expect(bloc.state.gradedCount, 2);
    expect(
      bloc.state.submissions.firstWhere((s) => s.submissionId == 'sub-2').grade,
      95,
    );

    // Publish -> marks assignment published locally
    bloc.add(const AssignmentGradesPublishRequested());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.publishSuccess, isTrue);
    expect(bloc.state.isPublished, isTrue);
  });

  test('plagiarism 404 sets reportNotReady; toggle updates Tier-1 report and list; pre-deadline gates mutations', () async {
    when(() => assignmentsRepo.getAssignmentSubmissions('c1', 'a1'))
        .thenAnswer((_) async => Right([sub1]));
    when(() => assignmentsRepo.getPlagiarismReport('c1', 'a1', 'sub-1'))
        .thenAnswer(
          (_) async => const Left(
            ServerFailure(
              'Plagiarism report not found',
              CourseAssignmentsRemoteDataSourceImpl
                  .plagiarismReportNotReadyErrorCode,
              404,
            ),
          ),
        );
    when(() => assignmentsRepo.updatePlagiarismStatus(any()))
        .thenAnswer((_) async => const Right(unit));

    final bloc = buildBloc(
      initialCourse: instructorCourse,
      initialAssignment: futureAssignment,
    );
    addTearDown(bloc.close);

    expect(bloc.state.isDeadlinePassed, isFalse);
    expect(bloc.state.canGrade, isTrue);
    expect(bloc.state.canPublish, isFalse);

    bloc.add(const AssignmentSubmissionsStarted());
    await Future<void>.delayed(Duration.zero);

    bloc.add(const AssignmentPlagiarismReportRequested('sub-1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.reportNotReady, isTrue);
    expect(bloc.state.plagiarismReport, isNull);

    // Loaded report + toggle cheating status
    const loadedReport = PlagiarismReport(
      id: 'rep-1',
      assignmentSubmissionId: 'sub-1',
      confidence: 0.9,
      category: 'High',
      riskScore: 0.85,
      reportJson: '{}',
      isCheated: true,
    );
    when(() => assignmentsRepo.getPlagiarismReport('c1', 'a1', 'sub-1'))
        .thenAnswer((_) async => const Right(loadedReport));
    bloc.add(const AssignmentPlagiarismReportRequested('sub-1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.plagiarismReport, loadedReport);

    bloc.add(
      const AssignmentPlagiarismStatusToggled(
        submissionId: 'sub-1',
        isCheated: false,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.plagiarismStatusUpdated, isTrue);
    expect(bloc.state.plagiarismReport?.isCheated, isFalse);
    expect(bloc.state.submissions.single.isCheated, isFalse);

    // Clear report wipes Tier-1 state
    bloc.add(const AssignmentPlagiarismReportCleared());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.plagiarismReport, isNull);
  });

  test('0ms revisit seeds submissions and refreshes silently; forceRefresh keeps existing plagiarism report visible', () async {
    when(() => assignmentsRepo.getCachedAssignmentSubmissionsSync('c1', 'a1'))
        .thenReturn([sub1]);
    final remoteCompleter =
        Completer<Either<Failure, List<AssignmentSubmissionListItem>>>();
    when(() => assignmentsRepo.getAssignmentSubmissions('c1', 'a1'))
        .thenAnswer((_) => remoteCompleter.future);

    final bloc = buildBloc(
      initialCourse: instructorCourse,
      initialAssignment: pastAssignment,
    );
    addTearDown(bloc.close);

    expect(bloc.state.status, AssignmentSubmissionsStatus.loaded);
    expect(bloc.state.submissions, [sub1]);

    bloc.add(const AssignmentSubmissionsStarted());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.status, AssignmentSubmissionsStatus.loaded);
    expect(bloc.state.isRefreshing, isTrue);

    remoteCompleter.complete(Right([sub1, sub2]));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.isRefreshing, isFalse);
    expect(bloc.state.submissions, [sub2, sub1]);

    // forceRefresh on PlagiarismReport keeps existing report visible while reloading
    const initialReport = PlagiarismReport(
      id: 'rep-1',
      assignmentSubmissionId: 'sub-1',
      confidence: 0.7,
      category: 'Medium',
      riskScore: 0.5,
      reportJson: '{}',
      isCheated: false,
    );
    const refreshedReport = PlagiarismReport(
      id: 'rep-1',
      assignmentSubmissionId: 'sub-1',
      confidence: 0.95,
      category: 'High',
      riskScore: 0.9,
      reportJson: '{}',
      isCheated: true,
    );
    when(() => assignmentsRepo.getPlagiarismReport('c1', 'a1', 'sub-1'))
        .thenAnswer((_) async => const Right(initialReport));
    bloc.add(const AssignmentPlagiarismReportRequested('sub-1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.plagiarismReport, initialReport);

    final reportCompleter = Completer<Either<Failure, PlagiarismReport>>();
    when(
      () => assignmentsRepo.getPlagiarismReport(
        'c1',
        'a1',
        'sub-1',
        forceRefresh: true,
      ),
    ).thenAnswer((_) => reportCompleter.future);
    bloc.add(
      const AssignmentPlagiarismReportRequested('sub-1', forceRefresh: true),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.isLoadingReport, isTrue);
    expect(bloc.state.plagiarismReport, initialReport);

    reportCompleter.complete(const Right(refreshedReport));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.isLoadingReport, isFalse);
    expect(bloc.state.plagiarismReport, refreshedReport);

    final cachedDetail = InstructorSubmissionDetail(
      submissionId: 'sub-2',
      studentUserId: 'u2',
      studentName: 'Omar Tarek',
      status: AssignmentSubmissionStatus.submitted,
      isLate: false,
      submissionDate: DateTime.utc(2026, 12, 3),
      attachments: const [],
      isCheated: false,
    );
    when(
      () => assignmentsRepo.getCachedSubmissionDetailSync('c1', 'a1', 'sub-2'),
    ).thenReturn(cachedDetail);
    when(
      () => assignmentsRepo.getCachedPlagiarismReportSync('c1', 'a1', 'sub-1'),
    ).thenReturn(refreshedReport);

    bloc.add(const AssignmentSubmissionDetailRequested('sub-2'));
    bloc.add(const AssignmentPlagiarismReportRequested('sub-1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.selectedDetail, cachedDetail);
    expect(bloc.state.isLoadingDetail, isFalse);
    expect(bloc.state.plagiarismReport, refreshedReport);
    expect(bloc.state.isLoadingReport, isFalse);
    verifyNever(
      () => assignmentsRepo.getInstructorSubmissionDetail('c1', 'a1', 'sub-2'),
    );
  });

  test('RBAC blocks student view immediately and 403 revocation sets accessRevoked', () async {
    final blocStudent = buildBloc(
      initialCourse: studentCourse,
      initialAssignment: pastAssignment,
    );
    addTearDown(blocStudent.close);
    blocStudent.add(const AssignmentSubmissionsStarted());
    await Future<void>.delayed(Duration.zero);
    expect(blocStudent.state.nonInstructorForbidden, isTrue);
    verifyNever(() => assignmentsRepo.getAssignmentSubmissions(any(), any()));

    when(
      () => assignmentsRepo.getAssignmentSubmissions('c1', 'a1'),
    ).thenAnswer((_) async => const Left(CourseAccessRevokedFailure('Kicked')));
    final blocRevoked = buildBloc(
      initialCourse: instructorCourse,
      initialAssignment: pastAssignment,
    );
    addTearDown(blocRevoked.close);
    blocRevoked.add(const AssignmentSubmissionsStarted());
    await Future<void>.delayed(Duration.zero);
    expect(blocRevoked.state.accessRevoked, isTrue);
  });
}
