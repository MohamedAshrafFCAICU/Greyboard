import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/courses/domain/entities/course_gradebook.dart';
import 'package:grey_board/features/courses/domain/entities/course_grades_inputs.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_grades_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/assign_student_grade_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/download_gradebook_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_gradebook_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/import_external_grades_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reorder_grade_items_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_grade_item_total_points_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_grades_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_grades_event.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_grades_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockGradesRepo extends Mock implements ICourseGradesRepository {}

void main() {
  late _MockGradesRepo repo;
  late StreamController<CourseGradebookSnapshot> updates;
  late StreamController<String> removed;

  const seededSnapshot = CourseGradebookSnapshot(
    courseId: 'c1',
    isStudentView: false,
    totalMaxPoints: 20,
    gradeItems: [
      GradeItem(
        gradeItemId: 'gi1',
        name: 'Quiz 1',
        totalPoints: 20,
        orderIndex: 0,
        type: GradeItemType.quiz,
      ),
    ],
    students: [
      StudentGradeRow(
        studentUserId: 'u1',
        studentIdInCourse: 'S001',
        fullName: 'Salma Hassan',
        grades: {'gi1': 18},
        totalScore: 18,
        totalPercentage: 90,
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const AssignStudentGradeInput(
        courseId: 'c1',
        gradeItemId: 'gi1',
        studentUserId: 'u1',
        score: 19,
      ),
    );
  });

  setUp(() {
    repo = _MockGradesRepo();
    updates = StreamController<CourseGradebookSnapshot>.broadcast();
    removed = StreamController<String>.broadcast();
    when(() => repo.gradesUpdates).thenAnswer((_) => updates.stream);
    when(() => repo.courseRemovedEvents).thenAnswer((_) => removed.stream);
    when(
      () => repo.getCachedGradebookSync(
        'c1',
        isStudentView: any(named: 'isStudentView'),
      ),
    ).thenReturn(null);
  });

  tearDown(() async {
    await updates.close();
    await removed.close();
  });

  CourseGradesBloc buildBloc({bool? initialIsStudentView}) {
    return CourseGradesBloc(
      courseId: 'c1',
      initialIsStudentView: initialIsStudentView,
      repository: repo,
      getCourseGradebookUseCase: GetCourseGradebookUseCase(repo),
      assignStudentGradeUseCase: AssignStudentGradeUseCase(repo),
      updateGradeItemTotalPointsUseCase: UpdateGradeItemTotalPointsUseCase(
        repo,
      ),
      reorderGradeItemsUseCase: ReorderGradeItemsUseCase(repo),
      importExternalGradesUseCase: ImportExternalGradesUseCase(repo),
      downloadGradebookUseCase: DownloadGradebookUseCase(repo),
    );
  }

  test('seeds initial state synchronously at 0ms when cache exists', () {
    when(() => repo.getCachedGradebookSync('c1', isStudentView: false))
        .thenReturn(
          const CourseGradesCacheSnapshot(
            snapshot: seededSnapshot,
            isHydrated: true,
          ),
        );

    final bloc = buildBloc(initialIsStudentView: false);
    expect(bloc.state.status, CourseGradesStatus.loaded);
    expect(bloc.state.badgeCount, 1);
    expect(bloc.state.students.single.totalScore, 18);
    bloc.close();
  });

  blocTest<CourseGradesBloc, CourseGradesState>(
    'suppresses error toast on passive offline load when cached snapshot is visible',
    build: () {
      when(() => repo.getCachedGradebookSync('c1', isStudentView: false))
          .thenReturn(
            const CourseGradesCacheSnapshot(
              snapshot: seededSnapshot,
              isHydrated: true,
            ),
          );
      when(
        () => repo.getCourseGradebook(
          'c1',
          isStudentView: false,
          forceRefresh: false,
        ),
      ).thenAnswer((_) async => const Left(NetworkFailure('No internet')));
      return buildBloc(initialIsStudentView: false);
    },
    act: (bloc) =>
        bloc.add(const CourseGradesLoadRequested(isStudentView: false)),
    expect: () => [
      isA<CourseGradesState>().having(
        (s) => s.isRefreshing,
        'isRefreshing',
        true,
      ),
      isA<CourseGradesState>()
          .having((s) => s.isRefreshing, 'isRefreshing', false)
          .having((s) => s.actionError, 'actionError', isNull),
    ],
  );

  blocTest<CourseGradesBloc, CourseGradesState>(
    'assignStudentGrade updates snapshot and sets scoreAssigned mutation',
    build: () {
      when(() => repo.assignStudentGrade(any()))
          .thenAnswer((_) async => const Right(seededSnapshot));
      return buildBloc(initialIsStudentView: false);
    },
    act: (bloc) => bloc.add(
      const CourseGradesAssignScoreRequested(
        AssignStudentGradeInput(
          courseId: 'c1',
          gradeItemId: 'gi1',
          studentUserId: 'u1',
          score: 19,
        ),
      ),
    ),
    expect: () => [
      isA<CourseGradesState>()
          .having((s) => s.isSubmitting, 'isSubmitting', true)
          .having((s) => s.busyKeys, 'busyKeys', {'u1::gi1'}),
      isA<CourseGradesState>()
          .having((s) => s.isSubmitting, 'isSubmitting', false)
          .having((s) => s.busyKeys, 'busyKeys', isEmpty)
          .having(
            (s) => s.lastMutation,
            'lastMutation',
            CourseGradesMutationKind.scoreAssigned,
          ),
    ],
  );

  blocTest<CourseGradesBloc, CourseGradesState>(
    'downloadGradebook emits exportedBytes and clears on CourseGradesExportCleared',
    build: () {
      when(() => repo.downloadGradebook('c1'))
          .thenAnswer((_) async => Right(Uint8List.fromList([0x50, 0x4B])));
      return buildBloc();
    },
    act: (bloc) async {
      bloc.add(const CourseGradesDownloadRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const CourseGradesExportCleared());
    },
    expect: () => [
      isA<CourseGradesState>().having(
        (s) => s.isExporting,
        'isExporting',
        true,
      ),
      isA<CourseGradesState>()
          .having((s) => s.isExporting, 'isExporting', false)
          .having((s) => s.exportedBytes, 'exportedBytes', isNotNull),
      isA<CourseGradesState>().having(
        (s) => s.exportedBytes,
        'exportedBytes',
        isNull,
      ),
    ],
  );
}
