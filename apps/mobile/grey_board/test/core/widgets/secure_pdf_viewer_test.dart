import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/services/secure_attachment_service.dart';
import 'package:grey_board/core/services/window_security_service.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/utils/media_file_validator.dart';
import 'package:grey_board/core/widgets/secure_attachment_viewer_parts.dart';
import 'package:grey_board/core/widgets/secure_attachment_viewer_screen.dart';
import 'package:grey_board/core/widgets/secure_pdf_viewer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class _MockSecureAttachmentService extends Mock
    implements SecureAttachmentService {}

class _SpyPdfViewerController extends PdfViewerController {
  final List<int> jumpedPages = <int>[];

  @override
  void jumpToPage(int pageNumber) {
    jumpedPages.add(pageNumber);
    super.jumpToPage(pageNumber);
  }
}

void main() {
  late _MockSecureAttachmentService attachmentService;

  final fakePdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31]);

  setUp(() {
    attachmentService = _MockSecureAttachmentService();
    when(
      () => attachmentService.savePdfPage(
        courseId: any(named: 'courseId'),
        attachmentId: any(named: 'attachmentId'),
        page: any(named: 'page'),
      ),
    ).thenAnswer((_) async {});
  });

  testWidgets(
    'SecureAttachmentViewerScreen opens cached PDF at 0ms without loading flash, removes file-size pill, restores saved page, and jumps via Arabic numerals',
    (tester) async {
      when(
        () =>
            attachmentService.getCachedSync(courseId: 'c1', attachmentId: 'p1'),
      ).thenReturn(
        LoadedAttachmentBytes(
          bytes: fakePdfBytes,
          kind: DownloadedAttachmentKind.pdf,
        ),
      );
      when(
        () => attachmentService.getSavedPdfPageSync(
          courseId: 'c1',
          attachmentId: 'p1',
        ),
      ).thenReturn(4);

      final spyController = _SpyPdfViewerController();
      addTearDown(spyController.dispose);
      int? receivedInitialPage;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SecureAttachmentViewerScreen(
            args: const AttachmentViewerArgs(
              courseId: 'c1',
              attachmentId: 'p1',
              endpointPath: '/download',
              fileName: 'lecture_4.pdf',
              fileSizeBytes: 172544,
            ),
            attachmentService: attachmentService,
            pdfControllerOverride: spyController,
            pdfViewerOverride:
                (bytes, controller, initialPage, onPageStateChanged) {
                  receivedInitialPage = initialPage;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    onPageStateChanged(initialPage, 10);
                  });
                  return const Center(child: Text('MOCK_PDF_CANVAS'));
                },
          ),
        ),
      );

      // Frame 0: zero loading flash when cached in RAM
      expect(find.byType(AttachmentViewerLoadingView), findsNothing);
      expect(find.text('MOCK_PDF_CANVAS'), findsOneWidget);
      expect(receivedInitialPage, equals(4));

      // File size pill (168.5 KB) removed from AppBar
      expect(find.textContaining('KB'), findsNothing);
      verifyNever(
        () => attachmentService.loadAttachmentBytes(
          courseId: any(named: 'courseId'),
          endpointPath: any(named: 'endpointPath'),
          attachmentId: any(named: 'attachmentId'),
          fileName: any(named: 'fileName'),
          onProgress: any(named: 'onProgress'),
          cancelToken: any(named: 'cancelToken'),
        ),
      );

      await tester.pumpAndSettle();

      // Saved page persisted (never reset back to 1) & AppBar shows 4 / 10
      verify(
        () => attachmentService.savePdfPage(
          courseId: 'c1',
          attachmentId: 'p1',
          page: 4,
        ),
      ).called(1);
      verifyNever(
        () => attachmentService.savePdfPage(
          courseId: 'c1',
          attachmentId: 'p1',
          page: 1,
        ),
      );
      expect(find.byKey(const Key('pdf_appbar_page_pill')), findsOneWidget);
      expect(find.text('\u20664 / 10\u2069'), findsOneWidget);

      // Tap AppBar page pill -> opens PdfPageJumpDialog
      await tester.tap(find.byKey(const Key('pdf_appbar_page_pill')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('pdf_jump_page_field')), findsOneWidget);

      // Invalid out-of-bounds page shows inline validation error & stays open
      await tester.enterText(
        find.byKey(const Key('pdf_jump_page_field')),
        '99',
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a page between \u20661\u2069 and \u206610\u2069.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pdf_jump_page_field')), findsOneWidget);

      // Enter Eastern Arabic numeral '٢' -> normalizes to page 2 and jumps
      await tester.enterText(find.byKey(const Key('pdf_jump_page_field')), '٢');
      await tester.pump();
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pdf_jump_page_field')), findsNothing);
      expect(spyController.jumpedPages, equals([2]));
    },
  );

  testWidgets(
    'PdfZoomControlCapsule steps +25% / -25%, resets to 100%, enforces disabled boundaries, and renders in AR RTL at 1.2x scale',
    (tester) async {
      double zoom = 1.0;

      Widget buildCapsule({required Locale locale, required double textScale}) {
        return StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              theme: AppTheme.getThemeData(
                AppThemeMode.oled,
                languageCode: locale.languageCode,
              ),
              locale: locale,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
              home: Scaffold(
                body: Center(
                  child: PdfZoomControlCapsule(
                    zoomLevel: zoom,
                    canZoomIn: zoom < 2.99,
                    canZoomOut: zoom > 1.01,
                    onZoomIn: () =>
                        setState(() => zoom = (zoom + 0.25).clamp(1.0, 3.0)),
                    onResetZoom: () => setState(() => zoom = 1.0),
                    onZoomOut: () =>
                        setState(() => zoom = (zoom - 0.25).clamp(1.0, 3.0)),
                  ),
                ),
              ),
            );
          },
        );
      }

      await tester.pumpWidget(
        buildCapsule(locale: const Locale('en'), textScale: 1.0),
      );
      expect(find.text('\u2066100%\u2069'), findsOneWidget);
      final capsuleSize = tester.getSize(find.byType(PdfZoomControlCapsule));
      expect(capsuleSize.width, lessThanOrEqualTo(44.0));

      // Step in to 150%
      await tester.tap(find.byKey(const Key('pdf_zoom_in_button')));
      await tester.pump();
      expect(find.text('\u2066125%\u2069'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pdf_zoom_in_button')));
      await tester.pump();
      expect(find.text('\u2066150%\u2069'), findsOneWidget);

      // Step out to 125%
      await tester.tap(find.byKey(const Key('pdf_zoom_out_button')));
      await tester.pump();
      expect(find.text('\u2066125%\u2069'), findsOneWidget);

      // Reset to 100%
      await tester.tap(find.byKey(const Key('pdf_zoom_reset_button')));
      await tester.pump();
      expect(find.text('\u2066100%\u2069'), findsOneWidget);

      // Zoom out below 100% stays clamped at 100%
      await tester.tap(find.byKey(const Key('pdf_zoom_out_button')));
      await tester.pump();
      expect(zoom, equals(1.0));

      // Step up to 300% cap and verify Arabic RTL + 1.2x scale zero overflow
      zoom = 2.75;
      await tester.pumpWidget(
        buildCapsule(locale: const Locale('ar'), textScale: 1.2),
      );
      await tester.tap(find.byKey(const Key('pdf_zoom_in_button')));
      await tester.pump();
      expect(find.text('\u2066300%\u2069'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pdf_zoom_in_button')));
      await tester.pump();
      expect(zoom, equals(3.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SecurePdfViewer displays graceful fallback card when plugin probe returns false',
    (tester) async {
      SecurePdfViewer.resetPluginProbeCacheForTest();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SecurePdfViewer(
              bytes: fakePdfBytes,
              pluginReadyChecker: () async => false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unable to open attachment'), findsOneWidget);
      expect(
        find.textContaining('PDF viewer plugin is not active'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SecureAttachmentViewerScreen acquires and releases FLAG_SECURE when preventRecording is true and gates Save button on allowDeviceDownload',
    (tester) async {
      final windowSecurity = _MockWindowSecurityService();
      when(() => windowSecurity.acquireSecureScreen(any()))
          .thenAnswer((_) async {});
      when(() => windowSecurity.releaseSecureScreen(any()))
          .thenAnswer((_) async {});
      when(
        () => attachmentService.getCachedSync(
          courseId: 'c1',
          attachmentId: 'p_sec',
        ),
      ).thenReturn(
        LoadedAttachmentBytes(
          bytes: fakePdfBytes,
          kind: DownloadedAttachmentKind.pdf,
        ),
      );
      when(
        () => attachmentService.getSavedPdfPageSync(
          courseId: 'c1',
          attachmentId: 'p_sec',
        ),
      ).thenReturn(null);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SecureAttachmentViewerScreen(
            args: const AttachmentViewerArgs(
              courseId: 'c1',
              attachmentId: 'p_sec',
              endpointPath: '/dl?mode=view',
              downloadEndpointPath: '/dl?mode=download',
              fileName: 'protected.pdf',
              fileSizeBytes: 1024,
              preventRecording: true,
              allowDeviceDownload: true,
            ),
            attachmentService: attachmentService,
            windowSecurityService: windowSecurity,
            saveFileOverride: ({dialogTitle, fileName, bytes}) async =>
                '/tmp/$fileName',
            pdfViewerOverride: (_, _, _, _) =>
                const Center(child: Text('MOCK_PDF_CANVAS')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      verify(() => windowSecurity.acquireSecureScreen(any())).called(1);
      expect(
        find.byKey(const Key('attachment_viewer_save_button')),
        findsOneWidget,
      );

      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      await tester.pump();
      verify(() => windowSecurity.releaseSecureScreen(any())).called(1);
    },
  );
}

class _MockWindowSecurityService extends Mock
    implements WindowSecurityService {}
