import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/services/secure_attachment_service.dart';
import 'package:grey_board/core/services/secure_media_preview_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/utils/field_update.dart';
import 'package:grey_board/core/utils/media_file_validator.dart';
import 'package:grey_board/core/widgets/app_action_button.dart';
import 'package:grey_board/core/widgets/media_player_screen.dart';
import 'package:grey_board/core/widgets/secure_attachment_viewer_screen.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_attachment.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_comment.dart';
import 'package:grey_board/features/courses/domain/entities/announcement_inputs.dart';
import 'package:grey_board/features/courses/domain/entities/course_announcement.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/course_workspace_tab.dart';
import 'package:grey_board/features/courses/domain/repositories/i_announcement_repository.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_repository.dart';
import 'package:grey_board/features/courses/domain/usecases/add_announcement_comment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/create_announcement_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_announcement_comment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/delete_announcement_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_announcement_comments_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_announcement_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_announcements_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/get_course_detail_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/leave_course_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/toggle_pin_announcement_comment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_announcement_comment_usecase.dart';
import 'package:grey_board/features/courses/domain/usecases/update_announcement_usecase.dart';
import 'package:grey_board/features/courses/presentation/bloc/announcement_comments_cubit.dart';
import 'package:grey_board/features/courses/presentation/bloc/announcements_bloc.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_workspace_bloc.dart';
import 'package:grey_board/features/courses/presentation/screens/course_workspace_screen.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_workspace_banner.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_workspace_tab_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCourseRepository extends Mock implements ICourseRepository {}

class _MockAnnouncementRepository extends Mock
    implements IAnnouncementRepository {}

class _MockSecureAttachmentService extends Mock
    implements SecureAttachmentService {}

void main() {
  late _MockCourseRepository courseRepo;
  late _MockAnnouncementRepository annRepo;
  late StreamController<CourseDetail> detailUpdates;
  late StreamController<String> courseRemoved;
  late StreamController<AnnouncementsCacheUpdate> annUpdates;
  late StreamController<String> annCourseRemoved;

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

  final sampleList = List<CourseAnnouncement>.generate(
    8,
    (i) => CourseAnnouncement(
      id: 'a$i',
      courseId: 'c1',
      createdByUserId: 'u1',
      createdByName: 'Dr. Omar',
      title: 'Announcement #$i',
      content: 'Body content for announcement $i with sufficient length.',
      isPinned: i == 0,
      allowComments: true,
      isEdited: i == 1,
      commentCount: i == 0 ? 3 : 0,
      attachmentCount: i == 0 ? 1 : 0,
      createdOn: DateTime.utc(2026, 12, 10, 12 - i),
    ),
  );

  final detailedA0 = sampleList.first.copyWith(
    attachments: FieldUpdate<List<AnnouncementAttachment>?>([
      AnnouncementAttachment(
        id: 'att1',
        fileName: 'syllabus.pdf',
        fileExtension: '.pdf',
        fileSize: 4096,
        createdOn: DateTime.utc(2026, 12, 10, 12),
      ),
    ]),
  );

  setUpAll(() {
    registerFallbackValue(
      const CreateAnnouncementInput(courseId: 'c1', title: 'T', content: 'C'),
    );
    registerFallbackValue(
      const UpdateAnnouncementInput(
        courseId: 'c1',
        announcementId: 'a0',
        title: 'T',
        content: 'C',
        isPinned: false,
        allowComments: true,
      ),
    );
  });

  setUp(() {
    courseRepo = _MockCourseRepository();
    annRepo = _MockAnnouncementRepository();
    detailUpdates = StreamController<CourseDetail>.broadcast();
    courseRemoved = StreamController<String>.broadcast();
    annUpdates = StreamController<AnnouncementsCacheUpdate>.broadcast();
    annCourseRemoved = StreamController<String>.broadcast();

    when(() => courseRepo.courseDetailUpdates)
        .thenAnswer((_) => detailUpdates.stream);
    when(() => courseRepo.courseRemovedEvents)
        .thenAnswer((_) => courseRemoved.stream);
    when(() => annRepo.announcementsUpdates)
        .thenAnswer((_) => annUpdates.stream);
    when(() => annRepo.courseRemovedEvents)
        .thenAnswer((_) => annCourseRemoved.stream);
  });

  tearDown(() async {
    await detailUpdates.close();
    await courseRemoved.close();
    await annUpdates.close();
    await annCourseRemoved.close();
  });

  void setViewport(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget buildWorkspace({
    required CourseDetail course,
    required List<CourseAnnouncement> items,
    Locale locale = const Locale('en'),
    double textScale = 1.0,
    AppThemeMode themeMode = AppThemeMode.light,
    AnnouncementCommentsCubit Function(CourseAnnouncement)? commentsBuilder,
    ValueChanged<AttachmentViewerArgs>? onOpenAttachmentOverride,
    ValueChanged<MediaPlayerArgs>? onOpenMediaOverride,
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

    when(() => annRepo.getCachedAnnouncementsSync(course.courseId))
        .thenReturn(AnnouncementsCacheSnapshot(items: items, isHydrated: true));
    when(
      () => annRepo.getAnnouncements(
        course.courseId,
        forceRefresh: any(named: 'forceRefresh'),
      ),
    ).thenAnswer((_) async => Right(items));

    final workspaceBloc = CourseWorkspaceBloc(
      courseId: course.courseId,
      initialTab: CourseWorkspaceTab.announcements,
      repository: courseRepo,
      getCourseDetailUseCase: GetCourseDetailUseCase(courseRepo),
      leaveCourseUseCase: LeaveCourseUseCase(courseRepo),
    );
    final annBloc = AnnouncementsBloc(
      courseId: course.courseId,
      repository: annRepo,
      getAnnouncementsUseCase: GetAnnouncementsUseCase(annRepo),
      getAnnouncementDetailUseCase: GetAnnouncementDetailUseCase(annRepo),
      createAnnouncementUseCase: CreateAnnouncementUseCase(annRepo),
      updateAnnouncementUseCase: UpdateAnnouncementUseCase(annRepo),
      deleteAnnouncementUseCase: DeleteAnnouncementUseCase(annRepo),
    );

    return MaterialApp(
      key: ValueKey(
        'workspace_${course.courseId}_${course.userRole.name}_${course.isArchived}_${items.length}_${themeMode.name}_${locale.languageCode}',
      ),
      theme: AppTheme.getThemeData(
        themeMode,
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
        bloc: workspaceBloc,
        announcementsBloc: annBloc,
        announcementCommentsCubitBuilder: commentsBuilder,
        onOpenAttachmentOverride: onOpenAttachmentOverride,
        onOpenMediaOverride: onOpenMediaOverride,
      ),
    );
  }

  testWidgets(
    'Scrolling multi-post announcements feed collapses CourseWorkspaceBanner while pinning CourseWorkspaceTabBar',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      await tester.pumpWidget(
        buildWorkspace(course: creatorCourse, items: sampleList),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(CourseWorkspaceBanner), findsOneWidget);
      final initialTabBarY = tester
          .getTopLeft(find.byType(CourseWorkspaceTabBar))
          .dy;

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(CourseWorkspaceBanner), findsNothing);
      final pinnedTabBarY = tester
          .getTopLeft(find.byType(CourseWorkspaceTabBar))
          .dy;
      expect(pinnedTabBarY, lessThan(initialTabBarY));
      expect(pinnedTabBarY, greaterThanOrEqualTo(0));
    },
  );

  testWidgets(
    'Role & archive gating: active Creator sees FAB & tab pill count without redundant header; Student and Archived hide FAB and manage menus',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      await tester.pumpWidget(
        buildWorkspace(course: creatorCourse, items: [sampleList.first]),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('new_announcement_button')), findsNothing);
      expect(
        find.byKey(const Key('announcements_workspace_fab')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('workspace_tab_count_announcements')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('workspace_tab_count_announcements')),
          matching: find.text('\u20661\u2069'),
        ),
        findsOneWidget,
      );
      expect(find.text('\u2066(1)\u2069'), findsNothing);

      // Tapping FAB opens AnnouncementEditorSheet.
      await tester.tap(find.byKey(const Key('announcements_workspace_fab')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('announcement_title_field')), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        buildWorkspace(course: studentCourse, items: [sampleList.first]),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const Key('announcements_workspace_fab')),
        findsNothing,
      );
      expect(find.byKey(const Key('announcement_menu_a0')), findsNothing);

      await tester.pumpWidget(
        buildWorkspace(
          course: creatorCourse.copyWith(isArchived: true),
          items: [sampleList.first],
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const Key('announcements_workspace_fab')),
        findsNothing,
      );
      expect(find.byKey(const Key('announcement_menu_a0')), findsNothing);

      // Empty state keeps primary CTA for Creator, hides for Student.
      await tester.pumpWidget(
        buildWorkspace(course: creatorCourse, items: const []),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.widgetWithText(AppActionButton, 'New Announcement'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        buildWorkspace(course: studentCourse, items: const []),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.widgetWithText(AppActionButton, 'New Announcement'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Edit-mode lazy-loads collapsed attachments and enforces _hasChanges no-op guard',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      when(() => annRepo.getAnnouncementDetail('c1', 'a0'))
          .thenAnswer((_) async => Right(detailedA0));

      await tester.pumpWidget(
        buildWorkspace(course: creatorCourse, items: [sampleList.first]),
      );
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const Key('announcement_menu_a0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('announcement_edit_a0')));
      await tester.pumpAndSettle();

      verify(() => annRepo.getAnnouncementDetail('c1', 'a0')).called(1);
      expect(find.byKey(const Key('existing_att_att1')), findsOneWidget);

      final submitBtn = tester.widget<AppActionButton>(
        find.byKey(const Key('announcement_editor_submit_button')),
      );
      expect(submitBtn.onPressed, isNull);
      verifyNever(() => annRepo.updateAnnouncement(any()));

      await tester.enterText(
        find.byKey(const Key('announcement_title_field')),
        'Updated Midterm Title',
      );
      await tester.pump();
      final enabledSubmit = tester.widget<AppActionButton>(
        find.byKey(const Key('announcement_editor_submit_button')),
      );
      expect(enabledSubmit.onPressed, isNotNull);
    },
  );

  testWidgets(
    'Comments sheet defaults collapsed to 1st reply preview, expands to 2-level max visual indent with universal Replying-to mentions, and deletes recursively without refetch',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      final depth3Reply = AnnouncementComment(
        id: 'cm4',
        announcementId: 'a0',
        userId: 'u4',
        createdByName: 'Student D',
        parentCommentId: 'cm3',
        content: 'Tier 3 clamped reply',
        isPinned: false,
        isEdited: false,
        createdOn: DateTime.utc(2026, 12, 10, 12, 15),
      );
      final depth2Reply = AnnouncementComment(
        id: 'cm3',
        announcementId: 'a0',
        userId: 'u2',
        createdByName: 'Student B',
        parentCommentId: 'cm2',
        content: 'Deep reply text',
        isPinned: false,
        isEdited: false,
        createdOn: DateTime.utc(2026, 12, 10, 12, 10),
        replies: [depth3Reply],
      );
      final depth1Reply = AnnouncementComment(
        id: 'cm2',
        announcementId: 'a0',
        userId: 'u1',
        createdByName: 'Student A',
        parentCommentId: 'cm1',
        content: 'Mid reply text',
        isPinned: false,
        isEdited: false,
        createdOn: DateTime.utc(2026, 12, 10, 12, 5),
        replies: [depth2Reply],
      );
      final rootComment = AnnouncementComment(
        id: 'cm1',
        announcementId: 'a0',
        userId: 'u1',
        createdByName: 'Student A',
        content: 'Root comment text',
        isPinned: false,
        isEdited: false,
        createdOn: DateTime.utc(2026, 12, 10, 12),
        replies: [depth1Reply],
      );

      when(() => annRepo.getCachedCommentsSync('c1', 'a0')).thenReturn(null);
      when(() => annRepo.getComments('c1', 'a0'))
          .thenAnswer((_) async => Right([rootComment]));
      when(
        () => annRepo.deleteComment(
          'c1',
          'a0',
          'cm1',
          deletedCount: any(named: 'deletedCount'),
        ),
      ).thenAnswer((_) async {
        annUpdates.add(
          AnnouncementsCacheUpdate(
            courseId: 'c1',
            items: [detailedA0.copyWith(commentCount: 0)],
          ),
        );
        return const Right(4);
      });

      await tester.pumpWidget(
        buildWorkspace(
          course: creatorCourse,
          items: [detailedA0],
          commentsBuilder: (_) => AnnouncementCommentsCubit(
            courseId: 'c1',
            announcementId: 'a0',
            getCommentsUseCase: GetAnnouncementCommentsUseCase(annRepo),
            addCommentUseCase: AddAnnouncementCommentUseCase(annRepo),
            updateCommentUseCase: UpdateAnnouncementCommentUseCase(annRepo),
            deleteCommentUseCase: DeleteAnnouncementCommentUseCase(annRepo),
            togglePinCommentUseCase: TogglePinAnnouncementCommentUseCase(
              annRepo,
            ),
            currentUserIdOverride: 'u1',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Expand card a0 and open comments sheet
      await tester.tap(find.byKey(const Key('announcement_header_a0')));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('announcement_comments_trigger_a0')),
      );
      await tester.pumpAndSettle();

      // Default collapsed preview: root + first reply only + Show 2 more replies
      expect(find.byType(AnimatedSize), findsWidgets);
      expect(find.byKey(const Key('comment_card_cm1')), findsOneWidget);
      expect(find.byKey(const Key('comment_card_cm2')), findsOneWidget);
      expect(find.byKey(const Key('replying_to_badge_cm2')), findsOneWidget);
      expect(find.byKey(const Key('comment_card_cm3')), findsNothing);
      expect(find.byKey(const Key('comment_card_cm4')), findsNothing);
      expect(find.byKey(const Key('toggle_replies_cm1')), findsOneWidget);

      // Expand remaining replies -> mid-animation frame has zero overflow/errors
      await tester.tap(find.byKey(const Key('toggle_replies_cm1')));
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('comment_card_cm3')), findsOneWidget);
      expect(find.byKey(const Key('comment_card_cm4')), findsOneWidget);
      expect(find.byKey(const Key('replying_to_badge_cm3')), findsOneWidget);
      expect(find.byKey(const Key('replying_to_badge_cm4')), findsOneWidget);

      final cm1X = tester
          .getTopLeft(find.byKey(const Key('comment_card_cm1')))
          .dx;
      final cm2X = tester
          .getTopLeft(find.byKey(const Key('comment_card_cm2')))
          .dx;
      final cm3X = tester
          .getTopLeft(find.byKey(const Key('comment_card_cm3')))
          .dx;
      final cm4X = tester
          .getTopLeft(find.byKey(const Key('comment_card_cm4')))
          .dx;
      expect(cm2X, greaterThan(cm1X));
      expect(cm3X, greaterThan(cm2X));
      expect(cm4X, equals(cm3X));

      // Collapse back works
      await tester.ensureVisible(find.byKey(const Key('toggle_replies_cm1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('toggle_replies_cm1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('comment_card_cm3')), findsNothing);

      await tester.tap(find.byKey(const Key('comment_menu_cm1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('comment_delete_cm1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      verify(() => annRepo.deleteComment('c1', 'a0', 'cm1', deletedCount: 4))
          .called(1);
      // The bloc is seeded synchronously from getCachedAnnouncementsSync
      // (status: loaded), so the workspace skips the initial network load, and
      // deleting a comment must not trigger a refetch either -> zero calls.
      verifyNever(
        () => annRepo.getAnnouncements(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      );
    },
  );

  testWidgets(
    'Comment send button icon uses high-contrast onPrimary color in both Light and OLED',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      for (final mode in [AppThemeMode.light, AppThemeMode.oled]) {
        when(() => annRepo.getCachedCommentsSync('c1', 'a0')).thenReturn(null);
        when(() => annRepo.getComments('c1', 'a0'))
            .thenAnswer((_) async => const Right([]));

        await tester.pumpWidget(
          buildWorkspace(
            course: creatorCourse,
            items: [detailedA0],
            themeMode: mode,
            commentsBuilder: (_) => AnnouncementCommentsCubit(
              courseId: 'c1',
              announcementId: 'a0',
              getCommentsUseCase: GetAnnouncementCommentsUseCase(annRepo),
              addCommentUseCase: AddAnnouncementCommentUseCase(annRepo),
              updateCommentUseCase: UpdateAnnouncementCommentUseCase(annRepo),
              deleteCommentUseCase: DeleteAnnouncementCommentUseCase(annRepo),
              togglePinCommentUseCase: TogglePinAnnouncementCommentUseCase(
                annRepo,
              ),
              currentUserIdOverride: 'u1',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        await tester.tap(find.byKey(const Key('announcement_header_a0')));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('announcement_comments_trigger_a0')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('comment_composer_field')),
          'Contrast check',
        );
        await tester.pump();

        final sendButtonFinder = find.byKey(
          const Key('comment_composer_send_button'),
        );
        final sendIcon = tester.widget<Icon>(
          find.descendant(of: sendButtonFinder, matching: find.byType(Icon)),
        );
        final ctx = tester.element(sendButtonFinder);
        final expectedScheme = Theme.of(ctx).colorScheme;
        expect(sendIcon.color, equals(expectedScheme.onPrimary));
        expect(sendIcon.color, isNot(equals(expectedScheme.primary)));

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'CourseWorkspaceScreen preserves vertical per-tab scroll and horizontal tab-bar scroll across tab switches',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      await tester.pumpWidget(
        buildWorkspace(course: creatorCourse, items: sampleList),
      );
      await tester.pump(const Duration(milliseconds: 100));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
      await tester.pumpAndSettle();
      final verticalController = tester
          .widget<CustomScrollView>(find.byType(CustomScrollView))
          .controller!;
      final savedOffset = verticalController.offset;
      expect(savedOffset, greaterThan(100));

      final tabBarFinder = find.descendant(
        of: find.byType(CourseWorkspaceTabBar),
        matching: find.byType(ListView),
      );
      await tester.drag(tabBarFinder, const Offset(-50, 0));
      await tester.pumpAndSettle();
      final tabScrollController = tester
          .widget<ListView>(tabBarFinder)
          .controller!;
      final savedTabBarOffset = tabScrollController.offset;
      expect(savedTabBarOffset, greaterThan(15));

      await tester.tap(find.byKey(const Key('workspace_tab_classwork')));
      await tester.pumpAndSettle();
      expect(tabScrollController.offset, closeTo(savedTabBarOffset, 1.0));

      await tester.tap(find.byKey(const Key('workspace_tab_announcements')));
      await tester.pumpAndSettle();
      expect(verticalController.offset, closeTo(savedOffset, 2.0));
      expect(tabScrollController.offset, closeTo(savedTabBarOffset, 1.0));
    },
  );

  testWidgets(
    'Arabic RTL layout at 1.2x text scale renders cleanly with zero overflow',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      await tester.pumpWidget(
        buildWorkspace(
          course: creatorCourse,
          items: [detailedA0],
          locale: const Locale('ar'),
          textScale: 1.2,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SecureAttachmentViewerScreen renders PDF, text, and restricted-format notice without download actions',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      final attachmentService = _MockSecureAttachmentService();
      when(
        () => attachmentService.getCachedSync(
          courseId: any(named: 'courseId'),
          attachmentId: any(named: 'attachmentId'),
        ),
      ).thenReturn(null);

      // 1. Restricted binary (.docx)
      when(
        () => attachmentService.loadAttachmentBytes(
          courseId: 'c1',
          endpointPath: any(named: 'endpointPath'),
          attachmentId: 'att_doc',
          fileName: 'lab.docx',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => LoadedAttachmentBytes(
          bytes: Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]),
          kind: DownloadedAttachmentKind.unsupportedBinary,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SecureAttachmentViewerScreen(
            args: const AttachmentViewerArgs(
              courseId: 'c1',
              attachmentId: 'att_doc',
              endpointPath: '/download',
              fileName: 'lab.docx',
              fileSizeBytes: 2048,
              allowDeviceDownload: false,
            ),
            attachmentService: attachmentService,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('In-App Preview Unavailable'), findsOneWidget);
      expect(find.text('Protected Course File'), findsOneWidget);

      // 2. PDF override rendering
      when(
        () => attachmentService.loadAttachmentBytes(
          courseId: 'c1',
          endpointPath: any(named: 'endpointPath'),
          attachmentId: 'att_pdf',
          fileName: 'notes.pdf',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => LoadedAttachmentBytes(
          bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
          kind: DownloadedAttachmentKind.pdf,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SecureAttachmentViewerScreen(
            args: const AttachmentViewerArgs(
              courseId: 'c1',
              attachmentId: 'att_pdf',
              endpointPath: '/download',
              fileName: 'notes.pdf',
              fileSizeBytes: 4096,
              allowDeviceDownload: false,
            ),
            attachmentService: attachmentService,
            pdfBuilderOverride: (_) => const Center(child: Text('PDF_OK')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('PDF_OK'), findsOneWidget);

      // 3. Revocation 403 exits gracefully
      when(
        () => attachmentService.loadAttachmentBytes(
          courseId: 'c1',
          endpointPath: any(named: 'endpointPath'),
          attachmentId: 'att_revoked',
          fileName: 'secret.txt',
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(const CourseAccessRevokedException('Revoked', 403));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SecureAttachmentViewerScreen(
            args: const AttachmentViewerArgs(
              courseId: 'c1',
              attachmentId: 'att_revoked',
              endpointPath: '/download',
              fileName: 'secret.txt',
              fileSizeBytes: 100,
            ),
            attachmentService: attachmentService,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unable to open attachment'), findsOneWidget);
    },
  );

  testWidgets(
    'Announcement audio/video attachments route to MediaPlayerArgs while PDFs route to AttachmentViewerArgs',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      final detailedMixed = sampleList.first.copyWith(
        attachmentCount: 2,
        attachments: FieldUpdate<List<AnnouncementAttachment>?>([
          AnnouncementAttachment(
            id: 'att_pdf',
            fileName: 'slides.pdf',
            fileExtension: '.pdf',
            fileSize: 2048,
            createdOn: DateTime.utc(2026, 12, 10, 12),
          ),
          AnnouncementAttachment(
            id: 'att_mp3',
            fileName: 'voice_note.mp3',
            fileExtension: '.mp3',
            fileSize: 4096,
            createdOn: DateTime.utc(2026, 12, 10, 12),
          ),
        ]),
      );

      when(() => annRepo.getAnnouncementDetail('c1', 'a0'))
          .thenAnswer((_) async {
            annUpdates.add(
              AnnouncementsCacheUpdate(courseId: 'c1', items: [detailedMixed]),
            );
            return Right(detailedMixed);
          });

      AttachmentViewerArgs? openedDoc;
      MediaPlayerArgs? openedMedia;

      await tester.pumpWidget(
        buildWorkspace(
          course: studentCourse,
          items: [sampleList.first.copyWith(attachmentCount: 2)],
          onOpenAttachmentOverride: (a) => openedDoc = a,
          onOpenMediaOverride: (m) => openedMedia = m,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const Key('announcement_header_a0')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('announcement_attachment_att_pdf')),
      );
      await tester.pump();
      expect(openedDoc, isNotNull);
      expect(openedDoc!.attachmentId, 'att_pdf');

      await tester.tap(
        find.byKey(const Key('announcement_attachment_att_mp3')),
      );
      await tester.pump();
      expect(openedMedia, isNotNull);
      expect(openedMedia!.scope, MediaPreviewScope.announcements);
      expect(openedMedia!.itemId, 'att_mp3');
      expect(openedMedia!.isVideo, isFalse);
      expect(
        openedMedia!.endpointPath,
        '/api/course/c1/announcements/a0/attachments/att_mp3/download',
      );
      expect(openedMedia!.allowDeviceDownload, isFalse);
    },
  );

  testWidgets(
    'AnnouncementCard animates expand/collapse smoothly via AnimatedSize & AnimatedRotation in EN and AR',
    (tester) async {
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.pump);

      for (final locale in [const Locale('en'), const Locale('ar')]) {
        await tester.pumpWidget(
          buildWorkspace(
            course: studentCourse,
            items: [sampleList.first.copyWith(attachmentCount: 0)],
            locale: locale,
            textScale: 1.2,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(AnimatedSize), findsWidgets);
        expect(find.byType(AnimatedRotation), findsWidgets);

        await tester.tap(find.byKey(const Key('announcement_header_a0')));
        await tester.pump(const Duration(milliseconds: 110));
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('announcement_comments_trigger_a0')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('announcement_header_a0')));
        await tester.pump(const Duration(milliseconds: 110));
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('announcement_comments_trigger_a0')),
          findsNothing,
        );
      }
    },
  );
}
