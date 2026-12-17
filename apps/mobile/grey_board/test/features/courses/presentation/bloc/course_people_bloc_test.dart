import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_member.dart';
import 'package:grey_board/features/courses/domain/entities/course_people_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_people_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_people_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/manage_enrollment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reset_student_device_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/respond_to_enrollment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/respond_to_enrollments_bulk_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_people_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_people_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_people_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCoursePeopleRepository extends Mock
    implements ICoursePeopleRepository {}

void main() {
  late _MockCoursePeopleRepository repository;
  late StreamController<CoursePeopleSnapshot> updatesController;
  late StreamController<String> removedController;

  const sampleSnapshot = CoursePeopleSnapshot(
    courseId: 'c1',
    numberOfStudents: 1,
    instructors: [
      CourseMember(
        userId: 'i1',
        firstName: 'Ada',
        lastName: 'Lovelace',
        email: 'ada@fcai.edu',
        role: CourseMemberRole.instructor,
      ),
    ],
    students: [
      CourseMember(
        userId: 's1',
        firstName: 'Omar',
        lastName: 'Ali',
        email: 'omar@fcai.edu',
        studentIdInCourse: '2026001',
        role: CourseMemberRole.student,
      ),
    ],
    pendingRequests: [],
  );

  final samplePending = WaitingListRequest(
    userId: 'w1',
    firstName: 'Nour',
    lastName: 'Hassan',
    email: 'nour@fcai.edu',
    studentIdInCourse: '2026009',
    requestedAt: DateTime.utc(2026, 10, 5),
  );

  setUpAll(() {
    registerFallbackValue(
      const RespondToEnrollmentInput(
        courseId: 'c1',
        userId: 'w1',
        response: EnrollmentResponseChoice.accept,
      ),
    );
    registerFallbackValue(
      const RespondToEnrollmentsBulkInput(
        courseId: 'c1',
        userIds: ['w1'],
        response: EnrollmentResponseChoice.accept,
      ),
    );
    registerFallbackValue(
      const ManageEnrollmentInput(
        courseId: 'c1',
        userId: 's1',
        action: CoursePeopleAction.remove,
      ),
    );
  });

  setUp(() {
    repository = _MockCoursePeopleRepository();
    updatesController = StreamController<CoursePeopleSnapshot>.broadcast();
    removedController = StreamController<String>.broadcast();
    when(() => repository.peopleUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedController.stream);
    when(() => repository.getCachedPeopleSync('c1')).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
    await removedController.close();
  });

  CoursePeopleBloc createBloc() => CoursePeopleBloc(
    courseId: 'c1',
    repository: repository,
    getCoursePeopleUseCase: GetCoursePeopleUseCase(repository),
    respondToEnrollmentUseCase: RespondToEnrollmentUseCase(repository),
    respondToEnrollmentsBulkUseCase: RespondToEnrollmentsBulkUseCase(
      repository,
    ),
    manageEnrollmentUseCase: ManageEnrollmentUseCase(repository),
    resetStudentDeviceUseCase: ResetStudentDeviceUseCase(repository),
  );

  test('seeds 0ms cached snapshot synchronously when available', () {
    when(() => repository.getCachedPeopleSync('c1')).thenReturn(
      const CoursePeopleCacheSnapshot(
        snapshot: sampleSnapshot,
        isHydrated: true,
      ),
    );

    final bloc = createBloc();
    expect(bloc.state.status, CoursePeopleStatus.loaded);
    expect(bloc.state.snapshot, sampleSnapshot);
    bloc.close();
  });

  blocTest<CoursePeopleBloc, CoursePeopleState>(
    'suppresses passive connectivity error toast when cached content is visible',
    build: () {
      when(() => repository.getCachedPeopleSync('c1')).thenReturn(
        const CoursePeopleCacheSnapshot(
          snapshot: sampleSnapshot,
          isHydrated: false,
        ),
      );
      when(
        () => repository.getCoursePeople(
          'c1',
          allowWaitlist: false,
          forceRefresh: false,
        ),
      ).thenAnswer((_) async => const Left(NetworkFailure('No internet')));
      return createBloc();
    },
    act: (bloc) =>
        bloc.add(const CoursePeopleLoadRequested(allowWaitlist: false)),
    expect: () => [
      isA<CoursePeopleState>().having(
        (s) => s.isRefreshing,
        'isRefreshing',
        true,
      ),
      isA<CoursePeopleState>()
          .having((s) => s.isRefreshing, 'isRefreshing', false)
          .having((s) => s.actionError, 'actionError', isNull),
    ],
  );

  blocTest<CoursePeopleBloc, CoursePeopleState>(
    'allowWaitlist flip resets segment & selection and forces refresh',
    build: () {
      final waitlistSnap = sampleSnapshot.copyWith(
        pendingRequests: [samplePending],
      );
      when(
        () => repository.getCoursePeople(
          'c1',
          allowWaitlist: true,
          forceRefresh: false,
        ),
      ).thenAnswer((_) async => Right(waitlistSnap));
      when(
        () => repository.getCoursePeople(
          'c1',
          allowWaitlist: false,
          forceRefresh: true,
        ),
      ).thenAnswer((_) async => const Right(sampleSnapshot));
      return createBloc();
    },
    act: (bloc) async {
      bloc.add(const CoursePeopleLoadRequested(allowWaitlist: true));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CoursePeopleSegmentChanged(CoursePeopleSegment.requests));
      bloc.add(const CoursePeopleSelectionModeToggled(enabled: true));
      bloc.add(const CoursePeopleRequestSelectionToggled('w1'));
      bloc.add(const CoursePeopleAllowWaitlistSynced(false));
    },
    verify: (bloc) {
      expect(bloc.state.activeSegment, CoursePeopleSegment.members);
      expect(bloc.state.isSelectionMode, isFalse);
      expect(bloc.state.selectedUserIds, isEmpty);
      verify(
        () => repository.getCoursePeople(
          'c1',
          allowWaitlist: false,
          forceRefresh: true,
        ),
      ).called(1);
    },
  );

  blocTest<CoursePeopleBloc, CoursePeopleState>(
    'bulk respond emits bulkResponded mutation and clears selection',
    build: () {
      final waitlistSnap = sampleSnapshot.copyWith(
        pendingRequests: [samplePending],
      );
      when(
        () => repository.getCoursePeople(
          'c1',
          allowWaitlist: true,
          forceRefresh: false,
        ),
      ).thenAnswer((_) async => Right(waitlistSnap));
      when(() => repository.respondToEnrollmentsBulk(any())).thenAnswer(
        (_) async => Right((
          snapshot: sampleSnapshot.copyWith(numberOfStudents: 2),
          result: const BulkEnrollmentRespondResult(
            totalProcessed: 1,
            acceptedCount: 1,
            rejectedCount: 0,
            rejectedDueToCapacityCount: 0,
          ),
        )),
      );
      return createBloc();
    },
    act: (bloc) async {
      bloc.add(const CoursePeopleLoadRequested(allowWaitlist: true));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CoursePeopleSelectAllRequestsToggled());
      bloc.add(
        const CoursePeopleBulkRespondRequested(EnrollmentResponseChoice.accept),
      );
    },
    verify: (bloc) {
      expect(bloc.state.isSelectionMode, isFalse);
      expect(bloc.state.selectedUserIds, isEmpty);
      expect(bloc.state.lastMutation, CoursePeopleMutationKind.bulkResponded);
      expect(bloc.state.lastBulkResult?.acceptedCount, 1);
    },
  );

  blocTest<CoursePeopleBloc, CoursePeopleState>(
    'CourseAccessRevokedFailure flags accessRevoked',
    build: () {
      when(
        () => repository.getCoursePeople(
          'c1',
          allowWaitlist: false,
          forceRefresh: false,
        ),
      ).thenAnswer(
        (_) async => const Left(CourseAccessRevokedFailure('Forbidden')),
      );
      return createBloc();
    },
    act: (bloc) =>
        bloc.add(const CoursePeopleLoadRequested(allowWaitlist: false)),
    expect: () => [
      isA<CoursePeopleState>().having(
        (s) => s.status,
        'status',
        CoursePeopleStatus.loading,
      ),
      isA<CoursePeopleState>().having(
        (s) => s.accessRevoked,
        'accessRevoked',
        true,
      ),
    ],
  );

  blocTest<CoursePeopleBloc, CoursePeopleState>(
    'CoursePeopleResetDeviceRequested updates snapshot and sets deviceReset mutation',
    build: () {
      const boundSnap = CoursePeopleSnapshot(
        courseId: 'c1',
        numberOfStudents: 1,
        instructors: [],
        students: [
          CourseMember(
            userId: 's1',
            firstName: 'Omar',
            lastName: 'Ali',
            email: 'omar@fcai.edu',
            role: CourseMemberRole.student,
            hasBoundDevice: true,
            boundDeviceName: 'Pixel 9',
          ),
        ],
      );
      when(() => repository.getCachedPeopleSync('c1')).thenReturn(
        const CoursePeopleCacheSnapshot(snapshot: boundSnap, isHydrated: true),
      );
      when(
        () =>
            repository.resetStudentDevice(courseId: 'c1', studentUserId: 's1'),
      ).thenAnswer((_) async => const Right(sampleSnapshot));
      return createBloc();
    },
    act: (bloc) => bloc.add(
      const CoursePeopleResetDeviceRequested(
        CourseMember(
          userId: 's1',
          firstName: 'Omar',
          lastName: 'Ali',
          email: 'omar@fcai.edu',
          role: CourseMemberRole.student,
          hasBoundDevice: true,
          boundDeviceName: 'Pixel 9',
        ),
      ),
    ),
    verify: (bloc) {
      expect(bloc.state.lastMutation, CoursePeopleMutationKind.deviceReset);
      expect(bloc.state.snapshot?.students.single.hasBoundDevice, isFalse);
      verify(
        () =>
            repository.resetStudentDevice(courseId: 'c1', studentUserId: 's1'),
      ).called(1);
    },
  );
}
