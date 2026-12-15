import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/constants/media_limits.dart';
import 'package:grey_board/core/l10n/generated/app_localizations_en.dart';
import 'package:grey_board/core/utils/media_error_l10n.dart';
import 'package:grey_board/core/utils/media_file_validator.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  group('MediaFileValidator.validateAttachment', () {
    test('accepts valid PDF with %PDF magic signature', () async {
      final file = XFile.fromData(
        Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x37]),
        path: 'syllabus.pdf',
        name: 'syllabus.pdf',
      );
      final res = await MediaFileValidator.validateAttachment(file);
      expect(res.isValid, isTrue);
      expect(res.detectedExtension, 'pdf');
      expect(res.detectedMime, 'application/pdf');
    });

    test(
      'accepts staged scaled_*.jpg via fileNameOverride on dart:io',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('gb_scaled_');
        addTearDown(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
        final stagedFile = File('${tempDir.path}/uuid_scaled_1000012345.jpg');
        await stagedFile.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);

        final res = await MediaFileValidator.validateAttachment(
          XFile(stagedFile.path),
          fileNameOverride: 'scaled_1000012345.jpg',
        );
        expect(res.isValid, isTrue);
        expect(res.detectedExtension, 'jpg');
        expect(res.safeFileName, 'scaled_1000012345.jpg');
      },
    );

    test('rejects spoofed PDF carrying MZ executable header', () async {
      final file = XFile.fromData(
        Uint8List.fromList([0x4D, 0x5A, 0x90, 0x00, 0x03, 0x00]),
        path: 'lecture.pdf',
        name: 'lecture.pdf',
      );
      final res = await MediaFileValidator.validateAttachment(file);
      expect(res.isValid, isFalse);
      expect(res.errorCode, MediaValidationErrorCode.invalidSignature);
    });

    test('rejects executable double-extension (notes.exe.pdf) while allowing notes.py.txt', () async {
      final exeSpoof = XFile.fromData(
        Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]),
        path: 'notes.exe.pdf',
        name: 'notes.exe.pdf',
      );
      final spoofRes = await MediaFileValidator.validateAttachment(exeSpoof);
      expect(spoofRes.isValid, isFalse);
      expect(spoofRes.errorCode, MediaValidationErrorCode.suspiciousFileName);

      final codeNotes = XFile.fromData(
        Uint8List.fromList('print(1)\n'.codeUnits),
        path: 'notes.py.txt',
        name: 'notes.py.txt',
      );
      final okRes = await MediaFileValidator.validateAttachment(codeNotes);
      expect(okRes.isValid, isTrue);
      expect(okRes.detectedExtension, 'txt');
    });

    test('rejects disallowed executable extension', () async {
      final file = XFile.fromData(
        Uint8List.fromList([0x23, 0x21, 0x2F, 0x62, 0x69, 0x6E]),
        path: 'run.sh',
        name: 'run.sh',
      );
      final res = await MediaFileValidator.validateAttachment(file);
      expect(res.isValid, isFalse);
      expect(res.errorCode, MediaValidationErrorCode.disallowedExtension);
    });

    test('rejects files exceeding maxBytes cap', () async {
      final file = XFile.fromData(
        Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34]),
        path: 'big.pdf',
        name: 'big.pdf',
      );
      final res = await MediaFileValidator.validateAttachment(
        file,
        maxBytes: 4,
      );
      expect(res.isValid, isFalse);
      expect(res.errorCode, MediaValidationErrorCode.fileTooLarge);
    });

    test(
      'accepts valid UTF-8 text/code attachment and rejects NUL bytes',
      () async {
        final validTxt = XFile.fromData(
          Uint8List.fromList('print("hello")\n'.codeUnits),
          path: 'lab1.py',
          name: 'lab1.py',
        );
        final ok = await MediaFileValidator.validateAttachment(validTxt);
        expect(ok.isValid, isTrue);
        expect(ok.detectedExtension, 'py');

        final nulTxt = XFile.fromData(
          Uint8List.fromList([0x70, 0x72, 0x00, 0x69]),
          path: 'bad.txt',
          name: 'bad.txt',
        );
        final fail = await MediaFileValidator.validateAttachment(nulTxt);
        expect(fail.isValid, isFalse);
        expect(fail.errorCode, MediaValidationErrorCode.invalidSignature);
      },
    );

    test('attachment error copy never mentions photo or 5 MB image cap', () {
      final l10n = AppLocalizationsEn();
      for (final code in MediaValidationErrorCode.values) {
        final msg = l10n.attachmentValidationErrorMessage(code).toLowerCase();
        expect(msg, isNot(contains('photo')));
        expect(msg, isNot(contains('image')));
        expect(msg, isNot(contains('5 mb')));
      }
    });
  });

  group('MediaFileValidator.classifyDownloadedBytes', () {
    test('rejects HTML and JSON error payloads disguised as PDFs', () {
      final htmlBytes = Uint8List.fromList(
        '<html><body>404</body></html>'.codeUnits,
      );
      expect(
        MediaFileValidator.classifyDownloadedBytes(
          htmlBytes,
          fileName: 'slides.pdf',
        ),
        DownloadedAttachmentKind.invalid,
      );

      final jsonError = Uint8List.fromList('{"success":false}'.codeUnits);
      expect(
        MediaFileValidator.classifyDownloadedBytes(
          jsonError,
          fileName: 'slides.pdf',
        ),
        DownloadedAttachmentKind.invalid,
      );
    });

    test('detects valid PDF, raster image, text, and unsupported binary', () {
      expect(
        MediaFileValidator.classifyDownloadedBytes(
          Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]),
          fileName: 'doc.pdf',
        ),
        DownloadedAttachmentKind.pdf,
      );
      expect(
        MediaFileValidator.classifyDownloadedBytes(
          Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
          fileName: 'img.png',
        ),
        DownloadedAttachmentKind.image,
      );
      expect(
        MediaFileValidator.classifyDownloadedBytes(
          Uint8List.fromList('hello world'.codeUnits),
          fileName: 'readme.md',
        ),
        DownloadedAttachmentKind.text,
      );
      expect(
        MediaFileValidator.classifyDownloadedBytes(
          Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 0x14, 0x00]),
          fileName: 'archive.zip',
        ),
        DownloadedAttachmentKind.unsupportedBinary,
      );
      expect(MediaLimits.maxGeneralFileBytes, 50 * 1024 * 1024);
    });
  });

  group('Course Content category limits & extra media headers', () {
    test(
      'enforces per-category caps via maxBytesForCourseContentExtension',
      () {
        expect(
          MediaLimits.maxBytesForCourseContentExtension('pdf'),
          MediaLimits.maxDocumentBytes,
        );
        expect(
          MediaLimits.maxBytesForCourseContentExtension('.jpg'),
          MediaLimits.maxImageBytes,
        );
        expect(
          MediaLimits.maxBytesForCourseContentExtension('mp3'),
          MediaLimits.maxAudioBytes,
        );
        expect(
          MediaLimits.maxBytesForCourseContentExtension('.mp4'),
          MediaLimits.maxVideoBytes,
        );
      },
    );

    test('validates mkv, avi, and aac magic headers', () async {
      final mkv = XFile.fromData(
        Uint8List.fromList([0x1A, 0x45, 0xDF, 0xA3, 0x9F, 0x42]),
        path: 'demo.mkv',
        name: 'demo.mkv',
      );
      final mkvRes = await MediaFileValidator.validateAttachment(
        mkv,
        allowedExtensions: MediaLimits.allowedCourseContentExtensions,
      );
      expect(mkvRes.isValid, isTrue);

      final avi = XFile.fromData(
        Uint8List.fromList([
          0x52,
          0x49,
          0x46,
          0x46,
          0x00,
          0x00,
          0x00,
          0x00,
          0x41,
          0x56,
          0x49,
          0x20,
        ]),
        path: 'demo.avi',
        name: 'demo.avi',
      );
      final aviRes = await MediaFileValidator.validateAttachment(
        avi,
        allowedExtensions: MediaLimits.allowedCourseContentExtensions,
      );
      expect(aviRes.isValid, isTrue);

      final aac = XFile.fromData(
        Uint8List.fromList([0xFF, 0xF1, 0x50, 0x80, 0x02, 0x00]),
        path: 'voice.aac',
        name: 'voice.aac',
      );
      final aacRes = await MediaFileValidator.validateAttachment(
        aac,
        allowedExtensions: MediaLimits.allowedCourseContentExtensions,
      );
      expect(aacRes.isValid, isTrue);
    });
  });

  group('MediaFileValidator.classifyDownloadedMediaFile', () {
    test('accepts mp4, webm, mkv, avi video and mp3, wav, aac audio', () async {
      final tempDir = await Directory.systemTemp.createTemp('gb_media_hdr_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      Future<DownloadedMediaKind> check(String name, List<int> header) async {
        final f = File('${tempDir.path}/$name');
        await f.writeAsBytes(header);
        return MediaFileValidator.classifyDownloadedMediaFile(
          XFile(f.path),
          fileName: name,
        );
      }

      expect(
        await check('lec.mp4', [
          0x00,
          0x00,
          0x00,
          0x18,
          0x66,
          0x74,
          0x79,
          0x70,
          0x69,
          0x73,
          0x6F,
          0x6D,
        ]),
        DownloadedMediaKind.video,
      );
      expect(
        await check('lec.webm', [0x1A, 0x45, 0xDF, 0xA3, 0x9F, 0x42]),
        DownloadedMediaKind.video,
      );
      expect(
        await check('lec.mkv', [0x1A, 0x45, 0xDF, 0xA3, 0x93, 0x42]),
        DownloadedMediaKind.video,
      );
      expect(
        await check('lec.avi', [
          0x52,
          0x49,
          0x46,
          0x46,
          0x20,
          0x00,
          0x00,
          0x00,
          0x41,
          0x56,
          0x49,
          0x20,
        ]),
        DownloadedMediaKind.video,
      );
      expect(
        await check('voice.mp3', [0x49, 0x44, 0x33, 0x03, 0x00, 0x00]),
        DownloadedMediaKind.audio,
      );
      expect(
        await check('raw.mp3', [0xFF, 0xFB, 0x90, 0x64, 0x00, 0x00]),
        DownloadedMediaKind.audio,
      );
      expect(
        await check('clip.wav', [
          0x52,
          0x49,
          0x46,
          0x46,
          0x24,
          0x00,
          0x00,
          0x00,
          0x57,
          0x41,
          0x56,
          0x45,
        ]),
        DownloadedMediaKind.audio,
      );
      expect(
        await check('clip.aac', [0xFF, 0xF1, 0x50, 0x80, 0x02, 0x00]),
        DownloadedMediaKind.audio,
      );
    });

    test(
      'rejects executables, HTML/JSON error responses, and empty files',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('gb_media_bad_');
        addTearDown(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });

        Future<DownloadedMediaKind> check(String name, List<int> bytes) async {
          final f = File('${tempDir.path}/$name');
          await f.writeAsBytes(bytes);
          return MediaFileValidator.classifyDownloadedMediaFile(
            XFile(f.path),
            fileName: name,
          );
        }

        expect(await check('empty.mp4', []), DownloadedMediaKind.invalid);
        expect(
          await check('spoof.mp4', [0x4D, 0x5A, 0x90, 0x00, 0x03]),
          DownloadedMediaKind.invalid,
        );
        expect(
          await check('err.mp4', '<html>502</html>'.codeUnits),
          DownloadedMediaKind.invalid,
        );
        expect(
          await check('err.mp3', '{"statusCode":403}'.codeUnits),
          DownloadedMediaKind.invalid,
        );
      },
    );
  });
}
