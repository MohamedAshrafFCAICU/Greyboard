import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/features/courses/domain/entities/course_detail.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';
import 'package:grey_board/features/courses/domain/entities/offline_vault_entities.dart';
import 'package:grey_board/features/courses/domain/repositories/i_course_offline_vault_repository.dart';
import 'package:grey_board/features/courses/presentation/bloc/course_offline_vault_cubit.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_offline_banner_button.dart';
import 'package:grey_board/features/courses/presentation/widgets/course_offline_vault_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockOfflineRepo extends Mock implements ICourseOfflineVaultRepository {}

void main() {
  late _MockOfflineRepo repository;
  late StreamController<OfflineVaultCourseSummary?> summaryStream;
  late CourseOfflineVaultCubit cubit;

  const restrictedArchivedCourse = CourseDetail(
    courseId: 'c1',
    courseName: 'Distributed Systems Architecture & Consensus Protocols',
    courseCode: 'CS 410',
    generatedCode: 'DIST2026',
    numberOfStudentsEnrolled: 42,
    allowWaitlist: false,
    visibility: CourseVisibility.private,
    userRole: CourseUserRole.student,
    isArchived: true,
    allowDeviceDownload: false,
  );

  setUp(() {
    repository = _MockOfflineRepo();
    summaryStream = StreamController<OfflineVaultCourseSummary?>.broadcast();
    when(() => repository.getCourseSummarySync('c1')).thenReturn(null);
    when(() => repository.watchCourseSummary('c1'))
        .thenAnswer((_) => summaryStream.stream);
    when(() => repository.getTotalVaultUsageBytes()).thenAnswer((_) async => 0);
    cubit = CourseOfflineVaultCubit(courseId: 'c1', repository: repository);
  });

  tearDown(() async {
    await cubit.close();
    await summaryStream.close();
  });

  Widget wrapHost({
    required Widget child,
    Locale locale = const Locale('en'),
    double textScale = 1.0,
  }) {
    return MaterialApp(
      locale: locale,
      theme: AppTheme.getThemeData(AppThemeMode.light),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner!,
      ),
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets(
    'banner shows Offline, transitions to progress %, and shows Saved regardless of allowDeviceDownload & isArchived',
    (tester) async {
      final syncCompleter =
          Completer<Either<Failure, OfflineVaultSyncResult>>();
      when(
        () => repository.syncCourseTabs(
          courseId: 'c1',
          tabs: {
            OfflineVaultTab.announcements,
            OfflineVaultTab.classwork,
            OfflineVaultTab.content,
          },
          cancelSignal: any(named: 'cancelSignal'),
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((invocation) async {
        final onProgress =
            invocation.namedArguments[#onProgress]
                as void Function(OfflineVaultBatchProgress)?;
        onProgress?.call(
          const OfflineVaultBatchProgress(
            completedItems: 1,
            totalItems: 2,
            currentFileName: 'lecture.mp4',
            currentItemReceivedBytes: 500,
            currentItemTotalBytes: 1000,
          ),
        );
        return syncCompleter.future;
      });

      await tester.pumpWidget(
        wrapHost(
          child: Builder(
            builder: (context) => CourseOfflineBannerButton(
              cubit: cubit,
              onPressed: () => CourseOfflineVaultSheet.show(
                context,
                course: restrictedArchivedCourse,
                cubit: cubit,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Offline'), findsOneWidget);

      // Open sheet & pick custom tabs (AnimatedSize reveal)
      await tester.tap(find.byKey(const Key('course_offline_banner_button')));
      await tester.pumpAndSettle();
      expect(find.text('Save Course for Offline'), findsOneWidget);

      await tester.tap(find.byKey(const Key('offline_scope_custom_card')));
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('offline_tab_checkbox_announcements')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('offline_tab_checkbox_classwork')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('offline_tab_checkbox_content')),
        findsOneWidget,
      );

      // Switch back to All tabs and start sync
      await tester.tap(find.byKey(const Key('offline_scope_all_card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('offline_vault_primary_action')));
      await tester.pump();
      await tester.pump();

      // Sheet shows progress + Cancel; banner pill shows percentage
      expect(
        find.byKey(const Key('offline_vault_cancel_action')),
        findsOneWidget,
      );
      expect(find.textContaining('75%'), findsWidgets);

      final savedSummary = OfflineVaultCourseSummary(
        courseId: 'c1',
        savedTabs: const {
          OfflineVaultTab.announcements,
          OfflineVaultTab.classwork,
          OfflineVaultTab.content,
        },
        perTabItemCounts: const {
          OfflineVaultTab.announcements: 1,
          OfflineVaultTab.classwork: 0,
          OfflineVaultTab.content: 1,
        },
        perTabMetadataCounts: const {
          OfflineVaultTab.announcements: 1,
          OfflineVaultTab.classwork: 4,
          OfflineVaultTab.content: 1,
        },
        totalOriginalBytes: 2048,
        totalEncryptedBytes: 2200,
        lastSyncedAt: DateTime.utc(2026),
      );
      when(() => repository.getCourseSummarySync('c1'))
          .thenReturn(savedSummary);
      when(() => repository.getTotalVaultUsageBytes())
          .thenAnswer((_) async => 2200);

      syncCompleter.complete(
        Right(
          OfflineVaultSyncResult(
            summary: savedSummary,
            downloadedCount: 2,
            skippedCount: 0,
            prunedCount: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Saved'), findsOneWidget);
      expect(
        find.byKey(const Key('offline_vault_remove_action')),
        findsOneWidget,
      );

      // Selected & unselected radio indicators + solid filled red destructive button
      expect(
        find.byKey(const Key('offline_scope_indicator_selected')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('offline_scope_indicator_unselected')),
        findsOneWidget,
      );
      final removeMaterial = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const Key('offline_vault_remove_action')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(removeMaterial.color, equals(AppColors.danger));

      // Confirm remove dialog
      when(() => repository.removeOfflineCopy(courseId: 'c1'))
          .thenAnswer((_) async {
            when(() => repository.getCourseSummarySync('c1')).thenReturn(null);
            return const Right(null);
          });
      await tester.tap(find.byKey(const Key('offline_vault_remove_action')));
      await tester.pumpAndSettle();
      expect(find.text('Remove offline copy?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Open custom tab picker after save to verify Metadata synced badge
      await tester.tap(find.byKey(const Key('offline_scope_custom_card')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Metadata synced'), findsOneWidget);
    },
  );

  testWidgets(
    'CourseOfflineVaultSheet renders without overflow in AR RTL at 1.2x on narrow 360px viewport',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapHost(
          locale: const Locale('ar'),
          textScale: 1.2,
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => CourseOfflineVaultSheet.show(
                context,
                course: restrictedArchivedCourse,
                cubit: cubit,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
