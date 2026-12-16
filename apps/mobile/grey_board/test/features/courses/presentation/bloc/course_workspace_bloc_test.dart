import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/entities/delete_course_options.dart';
import 'package:grey_board/features/courses/domain/entities/update_course_input.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_course_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_settings_cubit.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_settings_state.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_state.dart';
import 'package:grey_board/features/courses/presentation/bloc/remove_course_cubit.dart';
import 'package:grey_board/features/courses/presentation/bloc/remove_course_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

void main() {
  late _MockCourseRepository repository;
  late StreamController<CourseDetail> detailUpdates;
  late StreamController<String> removedEvents;

  const creatorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    courseCode: 'CS 201',
    generatedCode: 'ALG12345',
    numberOfStudentsEnrolled: 24,
    allowWaitlist: false,
    visibility: CourseVisibility.private,
    userRole: CourseUserRole.creator,
  );

  const studentCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Algorithms',
    courseCode: 'CS 201',
    generatedCode: 'ALG12345',
    numberOfStudentsEnrolled: 24,
    allowWaitlist: false,
    visibility: CourseVisibility.private,
    userRole: CourseUserRole.student,
    studentIdInCourse: '20220001',
  );

  setUpAll(() {
    registerFallbackValue(
      const UpdateCourseInput(courseId: 'c1', courseName: 'Fallback'),
    );
    registerFallbackValue(const DeleteCourseOptions(deleteCourse: true));
  });

  setUp(() {
    repository = _MockCourseRepository();
    detailUpdates = StreamController<CourseDetail>.broadcast();
    removedEvents = StreamController<String>.broadcast();

    when(() => repository.courseDetailUpdates)
        .thenAnswer((_) => detailUpdates.stream);
    when(() => repository.courseRemovedEvents)
        .thenAnswer((_) => removedEvents.stream);
    when(
      () => repository.getCachedCourseDetailSync(
        any(),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenReturn(null);
  });

  tearDown(() async {
    await detailUpdates.close();
    await removedEvents.close();
  });

  group('CourseWorkspaceBloc', () {
    blocTest<CourseWorkspaceBloc, CourseWorkspaceState>(
      'seeds synchronously when cached and resolves Student people tab to announcements',
      build: () {
        when(
          () => repository.getCachedCourseDetailSync(
            'c1',
            isArchivedHint: any(named: 'isArchivedHint'),
          ),
        ).thenReturn(studentCourse);
        when(
          () => repository.getCourseDetail(
            'c1',
            forceRefresh: any(named: 'forceRefresh'),
            isArchivedHint: any(named: 'isArchivedHint'),
          ),
        ).thenAnswer((_) async => const Right(studentCourse));
        return CourseWorkspaceBloc(
          courseId: 'c1',
          initialTab: CourseWorkspaceTab.people,
          repository: repository,
          getCourseDetailUseCase: GetCourseDetailUseCase(repository),
          leaveCourseUseCase: LeaveCourseUseCase(repository),
        );
      },
      verify: (bloc) {
        expect(bloc.state.status, equals(CourseWorkspaceStatus.loaded));
        expect(bloc.state.activeTab, equals(CourseWorkspaceTab.announcements));
      },
    );

    blocTest<CourseWorkspaceBloc, CourseWorkspaceState>(
      'emits accessRevoked when CourseAccessRevokedFailure is returned',
      build: () {
        when(
          () => repository.getCourseDetail(
            'c1',
            forceRefresh: any(named: 'forceRefresh'),
            isArchivedHint: any(named: 'isArchivedHint'),
          ),
        ).thenAnswer(
          (_) async => const Left(CourseAccessRevokedFailure('Forbidden')),
        );
        return CourseWorkspaceBloc(
          courseId: 'c1',
          repository: repository,
          getCourseDetailUseCase: GetCourseDetailUseCase(repository),
          leaveCourseUseCase: LeaveCourseUseCase(repository),
        );
      },
      act: (bloc) => bloc.add(const CourseWorkspaceLoadRequested()),
      expect: () => [
        isA<CourseWorkspaceState>().having(
          (s) => s.status,
          'status',
          CourseWorkspaceStatus.loading,
        ),
        isA<CourseWorkspaceState>().having(
          (s) => s.accessRevoked,
          'accessRevoked',
          isTrue,
        ),
      ],
    );

    blocTest<CourseWorkspaceBloc, CourseWorkspaceState>(
      'emits didLeave on successful CourseWorkspaceLeaveRequested',
      build: () {
        when(
          () => repository.getCachedCourseDetailSync(
            'c1',
            isArchivedHint: any(named: 'isArchivedHint'),
          ),
        ).thenReturn(studentCourse);
        when(() => repository.leaveCourse('c1'))
            .thenAnswer((_) async => const Right(unit));
        return CourseWorkspaceBloc(
          courseId: 'c1',
          repository: repository,
          getCourseDetailUseCase: GetCourseDetailUseCase(repository),
          leaveCourseUseCase: LeaveCourseUseCase(repository),
        );
      },
      act: (bloc) => bloc.add(const CourseWorkspaceLeaveRequested()),
      expect: () => [
        isA<CourseWorkspaceState>().having(
          (s) => s.isLeaving,
          'isLeaving',
          true,
        ),
        isA<CourseWorkspaceState>()
            .having((s) => s.isLeaving, 'isLeaving', false)
            .having((s) => s.didLeave, 'didLeave', true),
      ],
    );

    blocTest<CourseWorkspaceBloc, CourseWorkspaceState>(
      'emits updated archived state and success message on CourseWorkspaceArchiveToggled',
      build: () {
        when(
          () => repository.getCachedCourseDetailSync(
            'c1',
            isArchivedHint: any(named: 'isArchivedHint'),
          ),
        ).thenReturn(creatorCourse);
        when(() => repository.archiveCourse('c1')).thenAnswer(
          (_) async => Right(creatorCourse.copyWith(isArchived: true)),
        );
        return CourseWorkspaceBloc(
          courseId: 'c1',
          repository: repository,
          getCourseDetailUseCase: GetCourseDetailUseCase(repository),
          leaveCourseUseCase: LeaveCourseUseCase(repository),
        );
      },
      act: (bloc) =>
          bloc.add(const CourseWorkspaceArchiveToggled(archive: true)),
      expect: () => [
        isA<CourseWorkspaceState>().having(
          (s) => s.isArchiving,
          'isArchiving',
          true,
        ),
        isA<CourseWorkspaceState>()
            .having((s) => s.isArchiving, 'isArchiving', false)
            .having((s) => s.course?.isArchived, 'isArchived', true)
            .having(
              (s) => s.actionMessage,
              'actionMessage',
              CourseWorkspaceBloc.archivedMessageKey,
            ),
      ],
    );

    blocTest<CourseWorkspaceBloc, CourseWorkspaceState>(
      'maps CREATOR_ONLY error code cleanly on archive failure',
      build: () {
        when(
          () => repository.getCachedCourseDetailSync(
            'c1',
            isArchivedHint: any(named: 'isArchivedHint'),
          ),
        ).thenReturn(creatorCourse);
        when(() => repository.archiveCourse('c1')).thenAnswer(
          (_) async =>
              const Left(ServerFailure('Forbidden', 'CREATOR_ONLY', 403)),
        );
        return CourseWorkspaceBloc(
          courseId: 'c1',
          repository: repository,
          getCourseDetailUseCase: GetCourseDetailUseCase(repository),
          leaveCourseUseCase: LeaveCourseUseCase(repository),
        );
      },
      act: (bloc) =>
          bloc.add(const CourseWorkspaceArchiveToggled(archive: true)),
      expect: () => [
        isA<CourseWorkspaceState>().having(
          (s) => s.isArchiving,
          'isArchiving',
          true,
        ),
        isA<CourseWorkspaceState>()
            .having((s) => s.isArchiving, 'isArchiving', false)
            .having(
              (s) => s.actionErrorCode,
              'actionErrorCode',
              'CREATOR_ONLY',
            ),
      ],
    );
  });

  group('CourseSettingsCubit', () {
    blocTest<CourseSettingsCubit, CourseSettingsState>(
      'submits UpdateCourseInput and maps validation errors',
      build: () {
        var calls = 0;
        when(() => repository.updateCourse(any())).thenAnswer((_) async {
          calls++;
          if (calls == 1) {
            return const Left(
              ValidationFailure(
                'Invalid',
                fieldErrors: {
                  'CourseName': ['Name is invalid'],
                },
              ),
            );
          }
          return const Right(creatorCourse);
        });
        return CourseSettingsCubit(
          updateCourseUseCase: UpdateCourseUseCase(repository),
        );
      },
      act: (cubit) async {
        await cubit.submit(
          const UpdateCourseInput(courseId: 'c1', courseName: 'Bad'),
        );
        await cubit.submit(
          const UpdateCourseInput(courseId: 'c1', courseName: 'Algorithms'),
        );
      },
      verify: (cubit) {
        expect(cubit.state.updatedCourse, equals(creatorCourse));
        expect(
          CourseSettingsCubit.hasStep1FieldError(const {
            'CourseName': ['err'],
          }),
          isTrue,
        );
      },
    );
  });

  group('RemoveCourseCubit', () {
    blocTest<RemoveCourseCubit, RemoveCourseState>(
      'enforces at least one selection before calling DeleteCourseUseCase',
      build: () {
        when(() => repository.deleteCourse('c1', any())).thenAnswer(
          (_) async => const Right(DeleteCourseResult(courseDeleted: false)),
        );
        return RemoveCourseCubit(
          deleteCourseUseCase: DeleteCourseUseCase(repository),
        );
      },
      act: (cubit) async {
        await cubit.submit('c1');
        expect(cubit.state.showSelectionRequiredError, isTrue);
        cubit.toggleAllDataSections();
        expect(cubit.state.options.areAllDataSectionsSelected, isTrue);
        await cubit.submit('c1');
      },
      verify: (cubit) {
        expect(cubit.state.result?.courseDeleted, isFalse);
        verify(() => repository.deleteCourse('c1', any())).called(1);
      },
    );
  });
}
