import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_gradebook.dart';
import 'package:grey_board/features/courses/domain/entities/course_grades_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_grades_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/assign_student_grade_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/download_gradebook_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_gradebook_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/import_external_grades_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reorder_grade_items_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_grade_item_total_points_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_grades_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/course_workspace_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/grade_import_sheet.dart';
import 'package:grey_board/features/courses/presentation/widgets/grades_tab_sliver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepo extends Mock implements ICourseRepository {}

class _MockGradesRepo extends Mock implements ICourseGradesRepository {}

void main() {
  late _MockCourseRepo courseRepo;
  late _MockGradesRepo gradesRepo;
  late StreamController<CourseDetail> detailUpdates;
  late StreamController<String> courseRemoved;
  late StreamController<CourseGradebookSnapshot> gradesUpdates;
  late StreamController<String> gradesCourseRemoved;

  const creatorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    courseCode: 'CS 410',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 2,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
  );

  final studentCourse = creatorCourse.copyWith(
    userRole: CourseUserRole.student,
  );

  const instructorSnapshot = CourseGradebookSnapshot(
    courseId: 'c1',
    isStudentView: false,
    totalMaxPoints: 30,
    gradeItems: [
      GradeItem(
        gradeItemId: 'gi1',
        name: 'Quiz 1',
        totalPoints: 10,
        orderIndex: 0,
        type: GradeItemType.quiz,
      ),
      GradeItem(
        gradeItemId: 'gi2',
        name: 'Assignment 1',
        totalPoints: 20,
        orderIndex: 1,
        type: GradeItemType.assignment,
      ),
    ],
    students: [
      StudentGradeRow(
        studentUserId: 'u1',
        studentIdInCourse: 'S2026001',
        fullName: 'Salma Hassan',
        grades: {'gi1': 8, 'gi2': 18},
        totalScore: 26,
        totalPercentage: 86.7,
      ),
      StudentGradeRow(
        studentUserId: 'u2',
        studentIdInCourse: 'S2026002',
        fullName: 'Omar Ali',
        grades: {'gi1': 7},
        totalScore: 7,
        totalPercentage: 23.3,
      ),
    ],
  );

  const studentSnapshot = CourseGradebookSnapshot(
    courseId: 'c1',
    isStudentView: true,
    totalMaxPoints: 30,
    gradeItems: [
      GradeItem(
        gradeItemId: 'gi1',
        name: 'Quiz 1',
        totalPoints: 10,
        orderIndex: 0,
        type: GradeItemType.quiz,
      ),
      GradeItem(
        gradeItemId: 'gi2',
        name: 'Assignment 1',
        totalPoints: 20,
        orderIndex: 1,
        type: GradeItemType.assignment,
      ),
    ],
    students: [
      StudentGradeRow(
        studentUserId: 'u1',
        studentIdInCourse: 'S2026001',
        fullName: 'Salma Hassan',
        grades: {'gi1': 8},
        totalScore: 8,
        totalPercentage: 26.7,
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const AssignStudentGradeInput(
        courseId: 'c1',
        gradeItemId: 'gi1',
        studentUserId: 'u1',
        score: 9,
      ),
    );
    registerFallbackValue(
      const UpdateGradeItemTotalPointsInput(
        courseId: 'c1',
        gradeItemId: 'gi1',
        totalPoints: 20,
      ),
    );
    registerFallbackValue(
      const ReorderGradeItemsInput(courseId: 'c1', items: []),
    );
    registerFallbackValue(
      const ImportExternalGradesInput(
        courseId: 'c1',
        filePath: '',
        fileName: 'ext.xlsx',
      ),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepo();
    gradesRepo = _MockGradesRepo();
    detailUpdates = StreamController<CourseDetail>.broadcast();
    courseRemoved = StreamController<String>.broadcast();
    gradesUpdates = StreamController<CourseGradebookSnapshot>.broadcast();
    gradesCourseRemoved = StreamController<String>.broadcast();

    when(() => courseRepo.courseDetailUpdates)
        .thenAnswer((_) => detailUpdates.stream);
    when(() => courseRepo.courseRemovedEvents)
        .thenAnswer((_) => courseRemoved.stream);
    when(() => gradesRepo.gradesUpdates)
        .thenAnswer((_) => gradesUpdates.stream);
    when(() => gradesRepo.courseRemovedEvents)
        .thenAnswer((_) => gradesCourseRemoved.stream);
    when(
      () => gradesRepo.getCachedGradebookSync(
        'c1',
        isStudentView: any(named: 'isStudentView'),
      ),
    ).thenReturn(null);
  });

  tearDown(() async {
    await detailUpdates.close();
    await courseRemoved.close();
    await gradesUpdates.close();
    await gradesCourseRemoved.close();
  });

  Future<void> pumpGradesWorkspace(
    WidgetTester tester, {
    required CourseDetail course,
    required CourseGradebookSnapshot snapshot,
    AppThemeMode themeMode = AppThemeMode.light,
    Locale locale = const Locale('en'),
    GradebookPickExcelCallback? pickExcelFile,
    GradebookSaveFileCallback? saveFileOverride,
  }) async {
    final isStudent = !course.isInstructorOrCreator;
    when(
      () => courseRepo.getCachedCourseDetailSync(
        'c1',
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenReturn(course);
    when(
      () => courseRepo.getCourseDetail(
        'c1',
        forceRefresh: any(named: 'forceRefresh'),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenAnswer((_) async => Right(course));
    when(
      () => gradesRepo.getCachedGradebookSync('c1', isStudentView: isStudent),
    ).thenReturn(
      CourseGradesCacheSnapshot(snapshot: snapshot, isHydrated: true),
    );
    when(
      () => gradesRepo.getCourseGradebook(
        'c1',
        isStudentView: isStudent,
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Right(snapshot));

    final workspaceBloc = CourseWorkspaceBloc(
      courseId: 'c1',
      initialTab: CourseWorkspaceTab.grades,
      repository: courseRepo,
      getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
      leaveCourseUseCase: LeaveCourseUseCase(courseRepo),
    );
    final gradesBloc = CourseGradesBloc(
      courseId: 'c1',
      initialIsStudentView: isStudent,
      repository: gradesRepo,
      getCourseGradebookUseCase: GetCourseGradebookUseCase(gradesRepo),
      assignStudentGradeUseCase: AssignStudentGradeUseCase(gradesRepo),
      updateGradeItemTotalPointsUseCase: UpdateGradeItemTotalPointsUseCase(
        gradesRepo,
      ),
      reorderGradeItemsUseCase: ReorderGradeItemsUseCase(gradesRepo),
      importExternalGradesUseCase: ImportExternalGradesUseCase(gradesRepo),
      downloadGradebookUseCase: DownloadGradebookUseCase(gradesRepo),
    );
    addTearDown(() async {
      await workspaceBloc.close();
      await gradesBloc.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.getThemeData(themeMode),
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CourseWorkspaceScreen(
          courseId: 'c1',
          initialTab: CourseWorkspaceTab.grades,
          bloc: workspaceBloc,
          gradesBloc: gradesBloc,
          pickGradebookExcelFile: pickExcelFile,
          saveGradebookFileOverride: saveFileOverride,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets(
    'student empty state shows EmptyStateIndicator instead of 0/0 card',
    (tester) async {
      await pumpGradesWorkspace(
        tester,
        course: studentCourse,
        snapshot: const CourseGradebookSnapshot(
          courseId: 'c1',
          isStudentView: true,
        ),
      );

      expect(find.byKey(const Key('grades_student_empty')), findsOneWidget);
      expect(
        find.byKey(const Key('grades_student_summary_card')),
        findsNothing,
      );
      expect(find.byKey(const Key('grades_import_fab')), findsNothing);
    },
  );

  testWidgets(
    'student populated view renders summary card, published items, and ungraded state',
    (tester) async {
      await pumpGradesWorkspace(
        tester,
        course: studentCourse,
        snapshot: studentSnapshot,
        themeMode: AppThemeMode.dark,
        locale: const Locale('ar'),
      );

      expect(
        find.byKey(const Key('grades_student_summary_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('grades_student_item_gi1')), findsOneWidget);
      expect(find.byKey(const Key('grades_student_item_gi2')), findsOneWidget);
      expect(find.textContaining('8'), findsWidgets);
    },
  );

  testWidgets(
    'instructor By Student & By Item views + dirty-checked Edit Score, Total Points & Reorder sheets',
    (tester) async {
      when(() => gradesRepo.assignStudentGrade(any()))
          .thenAnswer((_) async => const Right(instructorSnapshot));
      when(() => gradesRepo.updateTotalPoints(any()))
          .thenAnswer((_) async => const Right(instructorSnapshot));
      when(() => gradesRepo.reorderGradeItems(any()))
          .thenAnswer((_) async => const Right(instructorSnapshot));

      await pumpGradesWorkspace(
        tester,
        course: creatorCourse,
        snapshot: instructorSnapshot,
      );

      expect(find.byKey(const Key('grades_import_fab')), findsOneWidget);
      expect(find.byKey(const Key('grades_student_card_u1')), findsOneWidget);

      // Expand Salma Hassan and edit Quiz 1 score
      final toggleU1 = find.byKey(const Key('grades_student_toggle_u1'));
      await tester.ensureVisible(toggleU1);
      await tester.pumpAndSettle();
      await tester.tap(toggleU1);
      await tester.pumpAndSettle();
      final cellU1Gi1 = find.byKey(const Key('grades_cell_u1_gi1'));
      await tester.ensureVisible(cellU1Gi1);
      await tester.pumpAndSettle();
      await tester.tap(cellU1Gi1);
      await tester.pumpAndSettle();

      // Unchanged score disables Save Grade button
      final scoreSubmit = tester.widget<AppActionButton>(
        find.byKey(const Key('grade_edit_score_submit')),
      );
      expect(scoreSubmit.onPressed, isNull);

      await tester.enterText(
        find.byKey(const Key('grade_edit_score_field')),
        '9.5',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('grade_edit_score_submit')));
      await tester.pumpAndSettle();
      verify(() => gradesRepo.assignStudentGrade(any())).called(1);

      // Switch to By Item and test Edit Total Points
      final byItemTab = find.byKey(const Key('grades_subtab_by_item'));
      await tester.ensureVisible(byItemTab);
      await tester.pumpAndSettle();
      await tester.tap(byItemTab);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('grades_item_card_gi1')), findsOneWidget);

      final itemMenuGi1 = find.byKey(const Key('grades_item_menu_gi1'));
      await tester.ensureVisible(itemMenuGi1);
      await tester.pumpAndSettle();
      await tester.tap(itemMenuGi1);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grades_item_edit_points_gi1')));
      await tester.pumpAndSettle();

      final ptsSubmit = tester.widget<AppActionButton>(
        find.byKey(const Key('grade_total_points_submit')),
      );
      expect(ptsSubmit.onPressed, isNull);

      await tester.enterText(
        find.byKey(const Key('grade_total_points_field')),
        '25',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('grade_total_points_submit')));
      await tester.pumpAndSettle();
      verify(() => gradesRepo.updateTotalPoints(any())).called(1);

      // Open Reorder Columns sheet and move gi1 down
      await tester.tap(find.byKey(const Key('grades_overflow_menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grades_menu_reorder')));
      await tester.pumpAndSettle();

      final reorderSubmit = tester.widget<AppActionButton>(
        find.byKey(const Key('grade_reorder_submit')),
      );
      expect(reorderSubmit.onPressed, isNull);

      await tester.tap(find.byKey(const Key('grades_move_down_gi1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('grade_reorder_submit')));
      await tester.pumpAndSettle();
      verify(() => gradesRepo.reorderGradeItems(any())).called(1);
    },
  );

  testWidgets('instructor Import .xlsx and Export .xlsx flows', (tester) async {
    final savedFiles = <String>[];
    when(() => gradesRepo.importExternalGrades(any()))
        .thenAnswer((_) async => const Right(instructorSnapshot));
    when(() => gradesRepo.downloadGradebook('c1')).thenAnswer(
      (_) async => Right(Uint8List.fromList([0x50, 0x4B, 0x03, 0x04])),
    );

    await pumpGradesWorkspace(
      tester,
      course: creatorCourse,
      snapshot: instructorSnapshot,
      pickExcelFile: () async => XFile.fromData(
        Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]),
        name: 'midterm.xlsx',
      ),
      saveFileOverride:
          ({
            required String fileName,
            required Uint8List bytes,
            String mimeType = '',
            String? dialogTitle,
          }) async {
            savedFiles.add(fileName);
            return Uri.file('/tmp/$fileName');
          },
    );

    // Import .xlsx
    await tester.tap(find.byKey(const Key('grades_import_fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('grade_import_pick_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('grade_import_submit_button')));
    await tester.pumpAndSettle();
    verify(() => gradesRepo.importExternalGrades(any())).called(1);

    // Export .xlsx
    await tester.tap(find.byKey(const Key('grades_overflow_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('grades_menu_export')));
    await tester.pumpAndSettle();
    expect(savedFiles, equals(['gradebook.xlsx']));
  });
}
