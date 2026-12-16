import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_cache_snapshot.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_summary.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_archived_courses_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/archived_courses_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/archived_courses_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/archived_courses_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

void main() {
  late _MockCourseRepository repository;
  late GetArchivedCoursesUseCase getArchivedCourses;
  late StreamController<List<CourseSummary>> updatesController;

  const archivedList = [
    CourseSummary(
      courseId: 'arch1',
      courseName: 'Discrete Math',
      numberOfStudentsEnrolled: 120,
      creatorName: 'Dr. Hany',
      isArchived: true,
    ),
  ];

  setUp(() {
    repository = _MockCourseRepository();
    getArchivedCourses = GetArchivedCoursesUseCase(repository);
    updatesController = StreamController<List<CourseSummary>>.broadcast();
    when(() => repository.archivedCoursesUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.getCachedArchivedSync()).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
  });

  test('seeds synchronously from cached archived courses at 0ms', () {
    when(() => repository.getCachedArchivedSync()).thenReturn(
      const CourseCacheSnapshot(items: archivedList, isHydrated: true),
    );
    final bloc = ArchivedCoursesBloc(
      repository: repository,
      getArchivedCoursesUseCase: getArchivedCourses,
    );
    expect(bloc.state.status, equals(ArchivedCoursesStatus.loaded));
    expect(bloc.state.courses, equals(archivedList));
    bloc.close();
  });

  blocTest<ArchivedCoursesBloc, ArchivedCoursesState>(
    'loads archived courses and handles errors cleanly',
    build: () {
      when(
        () => repository.getArchivedCourses(search: null, forceRefresh: false),
      ).thenAnswer((_) async => const Right(archivedList));
      return ArchivedCoursesBloc(
        repository: repository,
        getArchivedCoursesUseCase: getArchivedCourses,
      );
    },
    act: (bloc) => bloc.add(const ArchivedCoursesLoadRequested()),
    expect: () => [
      isA<ArchivedCoursesState>().having(
        (s) => s.status,
        'status',
        ArchivedCoursesStatus.loading,
      ),
      isA<ArchivedCoursesState>()
          .having((s) => s.status, 'status', ArchivedCoursesStatus.loaded)
          .having((s) => s.courses, 'courses', archivedList),
    ],
  );

  blocTest<ArchivedCoursesBloc, ArchivedCoursesState>(
    'emits error state on failure when cache is empty',
    build: () {
      when(
        () => repository.getArchivedCourses(search: null, forceRefresh: false),
      ).thenAnswer((_) async => const Left(NetworkFailure('Offline')));
      return ArchivedCoursesBloc(
        repository: repository,
        getArchivedCoursesUseCase: getArchivedCourses,
      );
    },
    act: (bloc) => bloc.add(const ArchivedCoursesLoadRequested()),
    expect: () => [
      isA<ArchivedCoursesState>().having(
        (s) => s.status,
        'status',
        ArchivedCoursesStatus.loading,
      ),
      isA<ArchivedCoursesState>()
          .having((s) => s.status, 'status', ArchivedCoursesStatus.error)
          .having((s) => s.actionError, 'actionError', 'Offline'),
    ],
  );

  blocTest<ArchivedCoursesBloc, ArchivedCoursesState>(
    'unarchives course, tracks busy ID, removes row, and emits success toast key',
    build: () {
      when(() => repository.unarchiveCourse('arch1')).thenAnswer(
        (_) async => const Right(
          CourseDetail(
            courseId: 'arch1',
            courseName: 'Discrete Math',
            generatedCode: 'DM01',
            numberOfStudentsEnrolled: 120,
            allowWaitlist: false,
            visibility: CourseVisibility.private,
            userRole: CourseUserRole.creator,
            isArchived: false,
          ),
        ),
      );
      return ArchivedCoursesBloc(
        repository: repository,
        getArchivedCoursesUseCase: getArchivedCourses,
      );
    },
    seed: () => const ArchivedCoursesState(
      status: ArchivedCoursesStatus.loaded,
      courses: archivedList,
    ),
    act: (bloc) => bloc.add(const ArchivedCoursesUnarchiveRequested('arch1')),
    expect: () => [
      isA<ArchivedCoursesState>().having(
        (s) => s.unarchivingIds,
        'unarchivingIds',
        contains('arch1'),
      ),
      isA<ArchivedCoursesState>()
          .having((s) => s.unarchivingIds, 'unarchivingIds', isEmpty)
          .having((s) => s.courses, 'courses', isEmpty)
          .having(
            (s) => s.actionMessage,
            'actionMessage',
            ArchivedCoursesBloc.unarchivedMessageKey,
          ),
    ],
  );

  blocTest<ArchivedCoursesBloc, ArchivedCoursesState>(
    'clears busy ID and exposes actionErrorCode on CREATOR_ONLY failure',
    build: () {
      when(() => repository.unarchiveCourse('arch1')).thenAnswer(
        (_) async =>
            const Left(ServerFailure('Creator only', 'CREATOR_ONLY', 403)),
      );
      return ArchivedCoursesBloc(
        repository: repository,
        getArchivedCoursesUseCase: getArchivedCourses,
      );
    },
    seed: () => const ArchivedCoursesState(
      status: ArchivedCoursesStatus.loaded,
      courses: archivedList,
    ),
    act: (bloc) => bloc.add(const ArchivedCoursesUnarchiveRequested('arch1')),
    expect: () => [
      isA<ArchivedCoursesState>().having(
        (s) => s.unarchivingIds,
        'unarchivingIds',
        contains('arch1'),
      ),
      isA<ArchivedCoursesState>()
          .having((s) => s.unarchivingIds, 'unarchivingIds', isEmpty)
          .having((s) => s.actionErrorCode, 'actionErrorCode', 'CREATOR_ONLY'),
    ],
  );
}
