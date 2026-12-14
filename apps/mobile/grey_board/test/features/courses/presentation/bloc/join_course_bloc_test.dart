import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/models/paginated_result.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_summary.dart';
import 'package:grey_board/features/courses/domain/entities/join_course_result.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/get_public_courses_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/join_course_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/join_course_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/join_course_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/join_course_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

void main() {
  late _MockCourseRepository repository;
  late GetPublicCoursesUseCase getPublicCourses;
  late JoinCourseUseCase joinCourse;

  const publicPage1 = PaginatedResult<CourseSummary>(
    items: [
      CourseSummary(
        courseId: 'p1',
        courseName: 'Linear Algebra',
        numberOfStudentsEnrolled: 18,
        creatorName: 'Dr. Samir',
      ),
    ],
    pageIndex: 1,
    pageSize: 10,
    totalCount: 2,
    totalPages: 2,
    hasPreviousPage: false,
    hasNextPage: true,
  );

  const publicPage2 = PaginatedResult<CourseSummary>(
    items: [
      CourseSummary(
        courseId: 'p2',
        courseName: 'Compilers',
        numberOfStudentsEnrolled: 22,
        creatorName: 'Dr. Nadia',
      ),
    ],
    pageIndex: 2,
    pageSize: 10,
    totalCount: 2,
    totalPages: 2,
    hasPreviousPage: true,
    hasNextPage: false,
  );

  setUpAll(() {
    registerFallbackValue(const JoinCourseInput(courseId: 'p1'));
  });

  setUp(() {
    repository = _MockCourseRepository();
    getPublicCourses = GetPublicCoursesUseCase(repository);
    joinCourse = JoinCourseUseCase(repository);
  });

  blocTest<JoinCourseBloc, JoinCourseState>(
    'loads public courses and paginates load-more cleanly',
    build: () {
      when(
        () => repository.getPublicCourses(
          search: null,
          pageIndex: 1,
          pageSize: 10,
        ),
      ).thenAnswer((_) async => const Right(publicPage1));
      when(
        () => repository.getPublicCourses(
          search: null,
          pageIndex: 2,
          pageSize: 10,
        ),
      ).thenAnswer((_) async => const Right(publicPage2));
      return JoinCourseBloc(
        getPublicCoursesUseCase: getPublicCourses,
        joinCourseUseCase: joinCourse,
      );
    },
    act: (bloc) async {
      bloc.add(const JoinPublicCatalogLoadRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const JoinPublicCatalogLoadMoreRequested());
    },
    verify: (bloc) {
      expect(bloc.state.publicCourses.map((c) => c.courseId), ['p1', 'p2']);
      expect(bloc.state.hasNextPage, isFalse);
      expect(bloc.state.currentPage, equals(2));
    },
  );

  blocTest<JoinCourseBloc, JoinCourseState>(
    'handles StudentIdRequiredFailure -> inline StudentIdTaken error -> waitlisted success',
    build: () {
      when(() => repository.joinCourse(const JoinCourseInput(courseId: 'p1')))
          .thenAnswer((_) async => const Left(StudentIdRequiredFailure()));
      when(
        () => repository.joinCourse(
          const JoinCourseInput(courseId: 'p1', studentIdInCourse: '111'),
        ),
      ).thenAnswer(
        (_) async => const Left(
          ValidationFailure(
            'Student ID taken',
            fieldErrors: {
              'studentIdInCourse': ['Student ID already in use.'],
            },
          ),
        ),
      );
      when(
        () => repository.joinCourse(
          const JoinCourseInput(courseId: 'p1', studentIdInCourse: '222'),
        ),
      ).thenAnswer(
        (_) async => const Right(
          JoinCourseResult(
            courseId: 'p1',
            courseName: 'Linear Algebra',
            status: JoinCourseStatus.waitlisted,
            studentIdInCourse: '222',
          ),
        ),
      );
      return JoinCourseBloc(
        getPublicCoursesUseCase: getPublicCourses,
        joinCourseUseCase: joinCourse,
      );
    },
    act: (bloc) async {
      bloc.add(JoinPublicCourseRequested(publicPage1.items.first));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.needsStudentIdPrompt, isTrue);
      bloc.add(const JoinStudentIdSubmitted('111'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.studentIdError, equals('Student ID already in use.'));
      bloc.add(const JoinStudentIdSubmitted('222'));
    },
    verify: (bloc) {
      expect(bloc.state.needsStudentIdPrompt, isFalse);
      expect(bloc.state.completedResult?.isWaitlisted, isTrue);
      expect(bloc.state.completedResult?.courseName, equals('Linear Algebra'));
    },
  );

  blocTest<JoinCourseBloc, JoinCourseState>(
    'maps EntryCodeRequiredFailure to pendingEntryCodeCourse',
    build: () {
      when(() => repository.joinCourse(const JoinCourseInput(courseId: 'p1')))
          .thenAnswer((_) async => const Left(EntryCodeRequiredFailure()));
      return JoinCourseBloc(
        getPublicCoursesUseCase: getPublicCourses,
        joinCourseUseCase: joinCourse,
      );
    },
    act: (bloc) => bloc.add(JoinPublicCourseRequested(publicPage1.items.first)),
    verify: (bloc) {
      expect(bloc.state.needsEntryCodePrompt, isTrue);
      expect(bloc.state.pendingEntryCodeCourse?.courseId, equals('p1'));
    },
  );
}
