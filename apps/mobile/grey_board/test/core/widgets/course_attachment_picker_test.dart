import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/theme.dart';
import 'package:grey_board/core/widgets/course_attachment_picker.dart';
import 'package:grey_board/core/widgets/secure_pdf_viewer.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

final class _FakeContentPlatformFile extends PlatformFile {
  final Uint8List bytes;
  @override
  final String name;
  @override
  final Uri uri;

  _FakeContentPlatformFile({
    required this.name,
    required this.uri,
    required this.bytes,
  });

  @override
  String? get path => uri.toString();

  @override
  XFile get xFile => XFile(uri.toString(), name: name);

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

Future<T> _awaitWithRealIo<T>(WidgetTester tester, Future<T> future) async {
  var done = false;
  late T value;
  Object? error;
  StackTrace? stack;
  unawaited(
    future.then(
      (v) {
        value = v;
        done = true;
      },
      onError: (Object e, StackTrace st) {
        error = e;
        stack = st;
        done = true;
      },
    ),
  );
  for (var i = 0; i < 200 && !done; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  if (!done) {
    throw TimeoutException('Timed out waiting for async I/O in testWidgets');
  }
  if (error != null) {
    Error.throwWithStackTrace(error!, stack!);
  }
  return value;
}

void main() {
  testWidgets(
    'CourseAttachmentPicker opens modal and handles gallery scaled_*.jpg staging cleanly',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('gb_picker_gal_');
      final gallerySource = File('${tempDir.path}/scaled_10000999.jpg');
      gallerySource.writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);

      addTearDown(() async {
        await tester.pump();
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      final galleryCompleter = Completer<List<PickedAttachmentData>>();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('open_gallery_picker'),
                onPressed: () async {
                  final result = await CourseAttachmentPicker.show(
                    context,
                    tempDirectoryProvider: () async => tempDir,
                    pickFromGallery: () async => [XFile(gallerySource.path)],
                  );
                  galleryCompleter.complete(result);
                },
                child: const Text('Gallery'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_gallery_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('attachment_picker_gallery')));
      await tester.pumpAndSettle();

      final pickedFromGallery = await _awaitWithRealIo(
        tester,
        galleryCompleter.future,
      );
      expect(pickedFromGallery, hasLength(1));
      expect(pickedFromGallery.first.fileName, 'scaled_10000999.jpg');
      expect(
        pickedFromGallery.first.filePath,
        contains(CourseAttachmentPicker.stageFolderName),
      );
      expect(File(pickedFromGallery.first.filePath).existsSync(), isTrue);

      await _awaitWithRealIo(
        tester,
        CourseAttachmentPicker.cleanupStagedFiles([
          pickedFromGallery.first.filePath,
        ]),
      );
      expect(File(pickedFromGallery.first.filePath).existsSync(), isFalse);
    },
  );

  testWidgets(
    'CourseAttachmentPicker stages Android content:// PlatformFiles safely',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('gb_picker_uri_');

      addTearDown(() async {
        await tester.pump();
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      final contentUriCompleter = Completer<List<PickedAttachmentData>>();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('open_files_picker'),
                onPressed: () async {
                  final result = await CourseAttachmentPicker.show(
                    context,
                    tempDirectoryProvider: () async => tempDir,
                    pickPlatformFiles: (_) async => [
                      _FakeContentPlatformFile(
                        name: 'lecture_1.pdf',
                        uri: Uri.parse(
                          'content://com.android.providers.downloads/document/42',
                        ),
                        bytes: Uint8List.fromList([
                          0x25,
                          0x50,
                          0x44,
                          0x46,
                          0x2D,
                          0x31,
                          0x2E,
                          0x37,
                        ]),
                      ),
                    ],
                  );
                  contentUriCompleter.complete(result);
                },
                child: const Text('Files'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_files_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('attachment_picker_files')));
      await tester.pumpAndSettle();

      final pickedFromContentUri = await _awaitWithRealIo(
        tester,
        contentUriCompleter.future,
      );
      expect(pickedFromContentUri, hasLength(1));
      expect(pickedFromContentUri.first.fileName, 'lecture_1.pdf');
      expect(pickedFromContentUri.first.extension, 'pdf');
      expect(File(pickedFromContentUri.first.filePath).existsSync(), isTrue);
    },
  );

  testWidgets(
    'CourseAttachmentPicker surfaces non-photo error message on MissingPluginException',
    (tester) async {
      addTearDown(tester.pump);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('open_missing_plugin'),
                onPressed: () async {
                  await CourseAttachmentPicker.show(
                    context,
                    pickPlatformFiles: (_) async =>
                        throw MissingPluginException('pickFiles'),
                  );
                },
                child: const Text('Pick'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_missing_plugin')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('attachment_picker_files')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Unable to read the selected file. Please choose another file.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('photo'), findsNothing);
    },
  );

  testWidgets(
    'SecurePdfViewer displays graceful monochrome card when native plugin is unavailable',
    (tester) async {
      addTearDown(tester.pump);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getThemeData(AppThemeMode.light),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SecurePdfViewer(
              bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]),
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
}
