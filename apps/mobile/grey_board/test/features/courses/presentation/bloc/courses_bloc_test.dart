import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_cache_snapshot.dart';
import 'package:grey_board/features/courses/domain/entities/course_summary.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_enrolled_courses_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/courses_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/courses_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/courses_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

void main() {
  late _MockCourseRepository repository;
  late GetEnrolledCoursesUseCase getEnrolledCourses;
  late StreamController<List<CourseSummary>> updatesController;

  const sampleCourses = [
    CourseSummary(
      courseId: 'c1',
      courseName: 'Algorithms',
      numberOfStudentsEnrolled: 40,
      creatorName: 'Dr. Omar',
    ),
    CourseSummary(
      courseId: 'c2',
      courseName: 'Operating Systems',
      numberOfStudentsEnrolled: 35,
      creatorName: 'Dr. Mona',
    ),
  ];

  setUp(() {
    repository = _MockCourseRepository();
    getEnrolledCourses = GetEnrolledCoursesUseCase(repository);
    updatesController = StreamController<List<CourseSummary>>.broadcast();
    when(() => repository.enrolledCoursesUpdates)
        .thenAnswer((_) => updatesController.stream);
    when(() => repository.getCachedEnrolledSync()).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
  });

  test('seeds synchronously from cached enrolled courses at 0ms', () {
    when(() => repository.getCachedEnrolledSync()).thenReturn(
      const CourseCacheSnapshot(items: sampleCourses, isHydrated: true),
    );
    final bloc = CoursesBloc(
      repository: repository,
      getEnrolledCoursesUseCase: getEnrolledCourses,
    );
    expect(bloc.state.status, equals(CoursesStatus.loaded));
    expect(bloc.state.courses, equals(sampleCourses));
    bloc.close();
  });

  blocTest<CoursesBloc, CoursesState>(
    'loads courses and supports search + 0ms instant clear with forceRefresh: false',
    build: () {
      when(
        () => repository.getEnrolledCourses(search: null, forceRefresh: false),
      ).thenAnswer((_) async => const Right(sampleCourses));
      when(
        () =>
            repository.getEnrolledCourses(search: 'Algo', forceRefresh: false),
      ).thenAnswer((_) async => Right([sampleCourses.first]));
      return CoursesBloc(
        repository: repository,
        getEnrolledCoursesUseCase: getEnrolledCourses,
      );
    },
    act: (bloc) async {
      bloc.add(const CoursesLoadRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CoursesSearchChanged('Algo'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CoursesSearchChanged(''));
    },
    verify: (bloc) {
      expect(bloc.state.status, equals(CoursesStatus.loaded));
      expect(bloc.state.searchQuery, isEmpty);
      expect(bloc.state.courses, equals(sampleCourses));
      verify(
        () => repository.getEnrolledCourses(search: null, forceRefresh: false),
      ).called(2);
    },
  );

  blocTest<CoursesBloc, CoursesState>(
    'emits error state when initial load fails without cached courses',
    build: () {
      when(
        () => repository.getEnrolledCourses(search: null, forceRefresh: false),
      ).thenAnswer((_) async => const Left(ServerFailure('Server down')));
      return CoursesBloc(
        repository: repository,
        getEnrolledCoursesUseCase: getEnrolledCourses,
      );
    },
    act: (bloc) => bloc.add(const CoursesLoadRequested()),
    expect: () => [
      isA<CoursesState>().having(
        (s) => s.status,
        'status',
        CoursesStatus.loading,
      ),
      isA<CoursesState>()
          .having((s) => s.status, 'status', CoursesStatus.error)
          .having((s) => s.actionError, 'actionError', 'Server down'),
    ],
  );
}
