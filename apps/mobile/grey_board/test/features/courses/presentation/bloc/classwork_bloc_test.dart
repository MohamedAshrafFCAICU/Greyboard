import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_assignments_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_assignment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_assignment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_my_submission_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_assignment_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_assignments_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_my_assignment_submission_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/submit_assignment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_assignment_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/classwork_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/classwork_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/classwork_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockAssignmentsRepository extends Mock
    implements ICourseAssignmentsRepository {}

void main() {
  late _MockAssignmentsRepository repository;
  late StreamController<CourseAssignmentsCacheUpdate> updatesController;
  late StreamController<String> removedController;

  final dueFuture = DateTime.utc(2027, 1, 15, 23, 59);
  final createdOn = DateTime.utc(2026, 12, 1, 10, 0);

  CourseAssignment makeAssignment({
    String id = 'a1',
    String title = 'Lab 1',
    String? instructions,
    List<AssignmentAttachment>? attachments,
    int attachmentCount = 1,
    int submissionCount = 0,
  }) => CourseAssignment(
    id: id,
    courseId: 'c1',
    title: title,
    instructions: instructions,
    maxPoints: 100,
    dueDate: dueFuture,
    status: AssignmentStatus.launched,
    allowLateSubmission: true,
    latePenaltyPercentagePerDay: 10,
    latePenaltyDurationDays: 2,
    checkPlagiarism: false,
    isAutoGraded: false,
    attachmentCount: attachmentCount,
    submissionCount: submissionCount,
    attachments: attachments,
    createdOn: createdOn,
  );

  StudentAssignmentSubmission makeSubmission({
    String id = 'sub-1',
    String assignmentId = 'a1',
  }) => StudentAssignmentSubmission(
    id: id,
    assignmentId: assignmentId,
    studentUserId: 'stu-1',
    status: AssignmentSubmissionStatus.submitted,
    isLate: false,
    attachments: const [],
    createdOn: createdOn,
  );

  setUpAll(() {
    registerFallbackValue(
      CreateAssignmentInput(
        courseId: 'c1',
        title: 'Fallback',
        dueDateUtc: DateTime.utc(2027, 1, 1),
        maxPoints: 10,
      ),
    );
    registerFallbackValue(
      UpdateAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a1',
        title: 'Fallback',
        dueDateUtc: DateTime.utc(2027, 1, 1),
        maxPoints: 10,
      ),
    );
    registerFallbackValue(
      const SubmitAssignmentInput(
        courseId: 'c1',
        assignmentId: 'a1',
        files: [],
      ),
    );
  });

  setUp(() {
    repository = _MockAssignmentsRepository();
    updatesController =
        StreamController<CourseAssignmentsCacheUpdate>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => repository.assignmentsUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
    when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  ClassworkBloc buildBloc() => ClassworkBloc(
    courseId: 'c1',
    repository: repository,
    getAssignmentsUseCase: GetCourseAssignmentsUseCase(repository),
    getAssignmentDetailUseCase: GetAssignmentDetailUseCase(repository),
    createAssignmentUseCase: CreateAssignmentUseCase(repository),
    updateAssignmentUseCase: UpdateAssignmentUseCase(repository),
    deleteAssignmentUseCase: DeleteAssignmentUseCase(repository),
    getMySubmissionUseCase: GetMyAssignmentSubmissionUseCase(repository),
    submitAssignmentUseCase: SubmitAssignmentUseCase(repository),
    deleteMySubmissionUseCase: DeleteMySubmissionUseCase(repository),
  );

  test('0ms sync seeding hydrates initial state before load', () async {
    final seeded = makeAssignment(id: 'a_seed', title: 'Seeded Lab');
    when(() => repository.getCachedAssignmentsSync('c1')).thenReturn(
      CourseAssignmentsCacheSnapshot(assignments: [seeded], isHydrated: true),
    );

    final bloc = buildBloc();
    addTearDown(bloc.close);

    expect(bloc.state.status, ClassworkStatus.loaded);
    expect(bloc.state.assignments, [seeded]);
  });

  test('segment switching, lazy expand detail + student submission fetch, and prepare edit', () async {
    final summary = makeAssignment(id: 'a1', attachmentCount: 1);
    final hydrated = makeAssignment(
      id: 'a1',
      instructions: 'Detailed prompt',
      attachments: [
        AssignmentAttachment(
          id: 'att1',
          fileName: 'prompt.pdf',
          fileExtension: 'pdf',
          fileSize: 512,
          createdOn: createdOn,
        ),
      ],
    );
    final mySub = makeSubmission(assignmentId: 'a1');

    when(
      () => repository.getAssignments(
        'c1',
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Right([summary]));
    when(() => repository.getAssignmentDetail('c1', 'a1'))
        .thenAnswer((_) async => Right(hydrated));
    when(() => repository.getMySubmission('c1', 'a1'))
        .thenAnswer((_) async => Right(mySub));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(const ClassworkLoadRequested());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.assignments, [summary]);

    bloc.add(const ClassworkSegmentChanged(ClassworkSegment.quizzes));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.activeSegment, ClassworkSegment.quizzes);

    bloc.add(
      const ClassworkAssignmentExpansionToggled('a1', isStudentView: true),
    );
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.expandedIds, contains('a1'));
    verify(() => repository.getAssignmentDetail('c1', 'a1')).called(1);
    verify(() => repository.getMySubmission('c1', 'a1')).called(1);
    expect(bloc.state.mySubmissionsByAssignmentId['a1'], mySub);

    // Collapse and re-expand triggers 0 redundant detail/submission GETs
    bloc.add(
      const ClassworkAssignmentExpansionToggled('a1', isStudentView: true),
    );
    await Future<void>.delayed(Duration.zero);
    bloc.add(
      const ClassworkAssignmentExpansionToggled('a1', isStudentView: true),
    );
    await Future<void>.delayed(Duration.zero);
    verifyNever(() => repository.getAssignmentDetail('c1', 'a1'));
    verifyNever(() => repository.getMySubmission('c1', 'a1'));

    // Explicit pull-to-refresh resets hydration so next expand refreshes submission
    bloc.add(const ClassworkLoadRequested(forceRefresh: true));
    await Future<void>.delayed(Duration.zero);
    bloc.add(
      const ClassworkAssignmentExpansionToggled('a1', isStudentView: true),
    );
    await Future<void>.delayed(Duration.zero);
    bloc.add(
      const ClassworkAssignmentExpansionToggled('a1', isStudentView: true),
    );
    await Future<void>.delayed(Duration.zero);
    verify(() => repository.getMySubmission('c1', 'a1')).called(1);

    // Prepare edit reuses already-hydrated detail (0 additional detail GETs)
    bloc.add(const ClassworkPrepareEditRequested('a1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.readyToEditAssignment, hydrated);
    expect(bloc.state.editTriggerTimestamp, isNotNull);
  });

  test('CRUD, student submit/delete submission mutations, calm airplane mode, and revocation', () async {
    final created = makeAssignment(
      id: 'a2',
      title: 'Created',
      attachments: const [],
      attachmentCount: 0,
    );
    final updated = makeAssignment(
      id: 'a2',
      title: 'Updated',
      attachments: const [],
      attachmentCount: 0,
    );
    final sub = makeSubmission(assignmentId: 'a2');

    when(() => repository.createAssignment(any()))
        .thenAnswer((_) async => Right(created));
    when(() => repository.updateAssignment(any()))
        .thenAnswer((_) async => Right(updated));
    when(() => repository.deleteAssignment('c1', 'a2'))
        .thenAnswer((_) async => const Right(unit));
    when(() => repository.submitAssignment(any()))
        .thenAnswer((_) async => Right(sub));
    when(() => repository.deleteMySubmission('c1', 'a2'))
        .thenAnswer((_) async => const Right(unit));

    final bloc = buildBloc();
    addTearDown(bloc.close);

    bloc.add(
      ClassworkCreateAssignmentRequested(
        CreateAssignmentInput(
          courseId: 'c1',
          title: 'Created',
          dueDateUtc: dueFuture,
          maxPoints: 50,
        ),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.editorSuccess, isTrue);
    expect(bloc.state.lastMutation, ClassworkMutationKind.created);

    bloc.add(
      ClassworkUpdateAssignmentRequested(
        UpdateAssignmentInput(
          courseId: 'c1',
          assignmentId: 'a2',
          title: 'Updated',
          dueDateUtc: dueFuture,
          maxPoints: 50,
        ),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.editorSuccess, isTrue);
    expect(bloc.state.lastMutation, ClassworkMutationKind.updated);

    bloc.add(
      const ClassworkSubmitAssignmentRequested(
        SubmitAssignmentInput(courseId: 'c1', assignmentId: 'a2', files: []),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.submissionSuccess, isTrue);
    expect(bloc.state.lastMutation, ClassworkMutationKind.submitted);
    expect(bloc.state.hydratedMySubmissionIds, contains('a2'));

    // Expanding a2 right after submit triggers 0 redundant getMySubmission calls
    updatesController.add(
      CourseAssignmentsCacheUpdate(
        courseId: 'c1',
        assignments: [created],
        mySubmissionsByAssignmentId: {'a2': sub},
      ),
    );
    await Future<void>.delayed(Duration.zero);
    bloc.add(
      const ClassworkAssignmentExpansionToggled('a2', isStudentView: true),
    );
    await Future<void>.delayed(Duration.zero);
    verifyNever(() => repository.getMySubmission('c1', 'a2'));

    bloc.add(const ClassworkDeleteMySubmissionRequested('a2'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.submissionDeleteSuccess, isTrue);
    expect(bloc.state.lastMutation, ClassworkMutationKind.submissionDeleted);

    bloc.add(const ClassworkDeleteAssignmentRequested('a2'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.lastMutation, ClassworkMutationKind.deleted);

    // Calm Airplane Mode: NetworkFailure while cache visible preserves status=loaded
    updatesController.add(
      CourseAssignmentsCacheUpdate(courseId: 'c1', assignments: [created]),
    );
    await Future<void>.delayed(Duration.zero);

    when(() => repository.getAssignments('c1', forceRefresh: true))
        .thenAnswer((_) async => const Left(NetworkFailure('No internet')));
    bloc.add(const ClassworkLoadRequested(forceRefresh: true));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.status, ClassworkStatus.loaded);
    expect(bloc.state.assignments, [created]);
    expect(bloc.state.actionError, 'No internet');

    // Course revocation sets accessRevoked: true
    when(
      () => repository.getAssignments('c1', forceRefresh: true),
    ).thenAnswer((_) async => const Left(CourseAccessRevokedFailure('Kicked')));
    bloc.add(const ClassworkLoadRequested(forceRefresh: true));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.accessRevoked, isTrue);
  });
}
