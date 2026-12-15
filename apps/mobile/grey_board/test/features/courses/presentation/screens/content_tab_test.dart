import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/core/widgets/course_attachment_picker.dart';
import 'package:grey_board/core/widgets/secure_attachment_viewer_screen.dart';
import 'package:grey_board/features/courses/domain/entities/course_content_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_material.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/entities/material_module.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_content_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/create_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_course_material_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_content_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reorder_course_materials_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/reorder_material_modules_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_material_module_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/upload_course_material_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_content_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/course_workspace_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/material_upload_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockContentRepository extends Mock implements ICourseContentRepository {}

void main() {
  late _MockCourseRepository courseRepo;
  late _MockContentRepository contentRepo;
  late StreamController<CourseDetail> detailUpdates;
  late StreamController<String> courseRemoved;
  late StreamController<CourseContentCacheUpdate> contentUpdates;
  late StreamController<String> contentRemoved;

  const creatorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    courseCode: 'CS 410',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 40,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.creator,
  );

  const studentCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    courseCode: 'CS 410',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 40,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.student,
    studentIdInCourse: '20220001',
  );

  const archivedInstructorCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems',
    courseCode: 'CS 410',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 40,
    allowWaitlist: false,
    visibility: CourseVisibility.public,
    userRole: CourseUserRole.instructor,
    isArchived: true,
  );

  final samplePdf = CourseMaterial(
    id: 'mat1',
    moduleId: 'm1',
    fileName: 'lecture1.pdf',
    filePath: '/uploads/lecture1.pdf',
    fileExtension: '.pdf',
    fileSize: 2048,
    orderIndex: 1,
    createdOn: DateTime.utc(2026, 12, 10, 10),
  );

  final sampleVideo = CourseMaterial(
    id: 'mat2',
    moduleId: 'm1',
    fileName: 'recording.mp4',
    filePath: '/uploads/recording.mp4',
    fileExtension: '.mp4',
    fileSize: 12 * 1024 * 1024,
    orderIndex: 2,
    createdOn: DateTime.utc(2026, 12, 10, 11),
  );

  final sampleModule = MaterialModule(
    moduleId: 'm1',
    courseId: 'c1',
    name: 'Week 1: Raft Consensus',
    description: 'Core reading and slides',
    orderIndex: 1,
    createdOn: DateTime.utc(2026, 12, 10, 10),
    materials: [samplePdf, sampleVideo],
  );

  setUpAll(() {
    registerFallbackValue(const CreateModuleInput(courseId: 'c1', name: 'M'));
    registerFallbackValue(
      const UpdateModuleInput(courseId: 'c1', moduleId: 'm1', name: 'M'),
    );
    registerFallbackValue(
      const ReorderModulesInput(courseId: 'c1', moduleIds: ['m1']),
    );
    registerFallbackValue(
      const ReorderMaterialsInput(
        courseId: 'c1',
        moduleId: 'm1',
        materialIds: ['mat1'],
      ),
    );
    registerFallbackValue(
      const UploadMaterialInput(
        courseId: 'c1',
        moduleId: 'm1',
        file: AttachmentUploadInput(
          filePath: '',
          fileName: 'a.pdf',
          sizeBytes: 10,
          mimeType: 'application/pdf',
        ),
      ),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepository();
    contentRepo = _MockContentRepository();
    detailUpdates = StreamController<CourseDetail>.broadcast();
    courseRemoved = StreamController<String>.broadcast();
    contentUpdates = StreamController<CourseContentCacheUpdate>.broadcast();
    contentRemoved = StreamController<String>.broadcast();

    when(() => courseRepo.courseDetailUpdates)
        .thenAnswer((_) => detailUpdates.stream);
    when(() => courseRepo.courseRemovedEvents)
        .thenAnswer((_) => courseRemoved.stream);
    when(() => contentRepo.contentUpdates)
        .thenAnswer((_) => contentUpdates.stream);
    when(() => contentRepo.courseRemovedEvents)
        .thenAnswer((_) => contentRemoved.stream);
  });

  tearDown(() async {
    await detailUpdates.close();
    await courseRemoved.close();
    await contentUpdates.close();
    await contentRemoved.close();
  });

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget buildApp({
    required CourseDetail course,
    required List<MaterialModule> modules,
    CourseWorkspaceTab initialTab = CourseWorkspaceTab.content,
    Locale locale = const Locale('en'),
    double textScale = 1.0,
    ContentFilePickerCallback? pickMaterialFile,
    ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride,
  }) {
    when(
      () => courseRepo.getCachedCourseDetailSync(
        course.courseId,
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenReturn(course);
    when(
      () => courseRepo.getCourseDetail(
        course.courseId,
        forceRefresh: any(named: 'forceRefresh'),
        isArchivedHint: any(named: 'isArchivedHint'),
      ),
    ).thenAnswer((_) async => Right(course));
    when(
      () => contentRepo.getCachedContentSync(course.courseId),
    ).thenReturn(CourseContentCacheSnapshot(items: modules, isHydrated: true));
    when(
      () => contentRepo.getModulesWithContent(
        course.courseId,
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Right(modules));

    final workspaceBloc = CourseWorkspaceBloc(
      courseId: course.courseId,
      initialTab: initialTab,
      repository: courseRepo,
      getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
      leaveCourseUseCase: LeaveCourseUseCase(courseRepo),
    );
    final contentBloc = CourseContentBloc(
      courseId: course.courseId,
      repository: contentRepo,
      getCourseContentUseCase: GetCourseContentUseCase(contentRepo),
      createModuleUseCase: CreateMaterialModuleUseCase(contentRepo),
      updateModuleUseCase: UpdateMaterialModuleUseCase(contentRepo),
      deleteModuleUseCase: DeleteMaterialModuleUseCase(contentRepo),
      reorderModulesUseCase: ReorderMaterialModulesUseCase(contentRepo),
      uploadMaterialUseCase: UploadCourseMaterialUseCase(contentRepo),
      deleteMaterialUseCase: DeleteCourseMaterialUseCase(contentRepo),
      reorderMaterialsUseCase: ReorderCourseMaterialsUseCase(contentRepo),
    );

    return MaterialApp(
      theme: AppTheme.getThemeData(
        AppThemeMode.light,
        languageCode: locale.languageCode,
      ),
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: CourseWorkspaceScreen(
        courseId: course.courseId,
        initialTab: initialTab,
        bloc: workspaceBloc,
        contentBloc: contentBloc,
        pickMaterialFile: pickMaterialFile,
        onOpenAttachmentOverride: onOpenAttachmentOverride,
      ),
    );
  }

  testWidgets(
    'Empty state keeps filled Add Module CTA, header has zero buttons, and FAB locks Add Content until a module exists',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(() => tester.pump());

      await tester.pumpWidget(
        buildApp(course: creatorCourse, modules: const []),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('content_add_module_button')), findsNothing);
      expect(
        find.byKey(const Key('content_add_material_button')),
        findsNothing,
      );
      expect(find.text('Course Materials'), findsOneWidget);

      expect(find.text('No modules yet'), findsOneWidget);
      expect(
        find.widgetWithText(AppActionButton, 'Add Module'),
        findsOneWidget,
      );

      expect(find.byKey(const Key('content_workspace_fab')), findsOneWidget);
      await tester.tap(find.byKey(const Key('content_workspace_fab')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('content_fab_add_module')), findsOneWidget);
      expect(find.byKey(const Key('content_fab_add_content')), findsOneWidget);
      expect(find.text('Add a module first'), findsOneWidget);

      await tester.tap(find.byKey(const Key('content_fab_add_content')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('upload_module_dropdown')), findsNothing);

      await tester.tap(find.byKey(const Key('app_fab_menu_scrim')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('content_fab_add_module')), findsNothing);
    },
  );

  testWidgets(
    'Creator creates module & uploads material via FAB, opens PDF via SecureAttachmentViewer, and sees Step 4B guard on MP4',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(() => tester.pump());

      final createdModule = MaterialModule(
        moduleId: 'm2',
        courseId: 'c1',
        name: 'Week 2: Paxos',
        orderIndex: 2,
        createdOn: DateTime.utc(2026, 12, 11, 10),
      );
      when(() => contentRepo.createModule(any())).thenAnswer((_) async {
        contentUpdates.add(
          CourseContentCacheUpdate(
            courseId: 'c1',
            items: [sampleModule, createdModule],
          ),
        );
        return Right(createdModule);
      });
      when(() => contentRepo.uploadMaterial(any())).thenAnswer((_) async {
        return Right(samplePdf);
      });

      AttachmentViewerArgs? openedArgs;
      await tester.pumpWidget(
        buildApp(
          course: creatorCourse,
          modules: [sampleModule],
          onOpenAttachmentOverride: (args) => openedArgs = args,
          pickMaterialFile: (_) async => [
            PickedAttachmentData(
              filePath: '',
              fileName: 'lab1.pdf',
              sizeBytes: 1024,
              mimeType: 'application/pdf',
              extension: 'pdf',
              bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]),
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('content_add_module_button')), findsNothing);
      expect(
        find.byKey(const Key('content_add_material_button')),
        findsNothing,
      );
      expect(find.text('Course Materials'), findsOneWidget);
      expect(find.text('\u2066(1)\u2069'), findsOneWidget);
      expect(find.byKey(const Key('content_workspace_fab')), findsOneWidget);

      await tester.tap(find.byKey(const Key('module_header_m1')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('material_tap_mat1')));
      await tester.pump();
      expect(openedArgs, isNotNull);
      expect(
        openedArgs!.endpointPath,
        '/api/course/c1/modules/m1/content/mat1/download',
      );
      expect(openedArgs!.allowDeviceDownload, isFalse);

      await tester.tap(find.byKey(const Key('material_tap_mat2')));
      await tester.pumpAndSettle();
      expect(find.text('In-App Media Playback Coming Next'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('content_workspace_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('content_fab_add_module')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('module_name_field')),
        'Week 2: Paxos',
      );
      await tester.tap(find.byKey(const Key('module_submit_button')));
      await tester.pumpAndSettle();
      verify(() => contentRepo.createModule(any())).called(1);

      await tester.tap(find.byKey(const Key('content_workspace_fab')));
      await tester.pumpAndSettle();
      expect(find.text('Add a module first'), findsNothing);
      await tester.tap(find.byKey(const Key('content_fab_add_content')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('upload_module_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Week 1: Raft Consensus').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('upload_pick_file_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('upload_content_submit_button')));
      await tester.pumpAndSettle();
      verify(() => contentRepo.uploadMaterial(any())).called(1);
    },
  );

  testWidgets(
    'FAB & mutation actions are hidden for Student, Archived courses, and non-Content tabs',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(() => tester.pump());

      await tester.pumpWidget(
        buildApp(course: studentCourse, modules: [sampleModule]),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('content_workspace_fab')), findsNothing);
      expect(find.byKey(const Key('module_actions_m1')), findsNothing);

      await tester.pumpWidget(
        buildApp(course: archivedInstructorCourse, modules: [sampleModule]),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('content_workspace_fab')), findsNothing);
      expect(find.byKey(const Key('module_actions_m1')), findsNothing);

      await tester.pumpWidget(
        buildApp(
          course: creatorCourse,
          modules: [sampleModule],
          initialTab: CourseWorkspaceTab.grades,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('content_workspace_fab')), findsNothing);
    },
  );

  testWidgets(
    'EN & AR 1.2x responsive layout + FAB menu across mobile, tablet, desktop',
    (tester) async {
      final viewports = [
        const Size(390, 844),
        const Size(768, 1024),
        const Size(1280, 800),
      ];
      for (final locale in [const Locale('en'), const Locale('ar')]) {
        for (final size in viewports) {
          setViewport(tester, size);
          await tester.pumpWidget(
            buildApp(
              course: creatorCourse,
              modules: [sampleModule],
              locale: locale,
              textScale: 1.2,
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(find.byKey(const Key('module_card_m1')), findsOneWidget);
          expect(
            find.byKey(const Key('content_workspace_fab')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('content_workspace_fab')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('content_fab_add_module')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('content_fab_add_content')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('app_fab_menu_scrim')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );
}
