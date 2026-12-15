import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/media_limits.dart';
import '../constants/storage_keys.dart';
import '../errors/exceptions.dart';
import '../utils/dio_error_parser.dart';
import '../utils/media_file_validator.dart';
import 'course_cache_security_purger.dart';
import 'gbenc_chunk_cipher.dart';
import 'storage_service.dart';

/// Stateless helper isolating per-user key management, download magic-byte
/// validation, and Dio revocation mapping from [EncryptedCourseVaultService].
class OfflineVaultDownloadHelper {
  const OfflineVaultDownloadHelper._();

  static Future<Uint8List> getOrCreateUserKey(
    FlutterSecureStorage secureStorage,
    String userId,
  ) async {
    final sanitized = StorageService.sanitizeUserId(userId);
    if (sanitized.isEmpty) {
      throw const CacheException('Cannot resolve vault key without user.');
    }
    final keyName = StorageKeys.offlineVaultMasterKey(sanitized);
    final raw = await secureStorage.read(key: keyName);
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = base64Url.decode(raw.trim());
        if (decoded.length == GbencChunkCipher.keyByteLength) {
          return Uint8List.fromList(decoded);
        }
      } catch (_) {}
    }
    final fresh = GbencChunkCipher.generateRandomKey();
    await secureStorage.write(key: keyName, value: base64UrlEncode(fresh));
    return fresh;
  }

  static Future<Uint8List?> readExistingUserKey(
    FlutterSecureStorage secureStorage,
    String userId,
  ) async {
    final sanitized = StorageService.sanitizeUserId(userId);
    if (sanitized.isEmpty) return null;
    final raw = await secureStorage.read(
      key: StorageKeys.offlineVaultMasterKey(sanitized),
    );
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = base64Url.decode(raw.trim());
      if (decoded.length == GbencChunkCipher.keyByteLength) {
        return Uint8List.fromList(decoded);
      }
    } catch (_) {}
    return null;
  }

  static Future<void> validateDownloadedFile(
    File dlFile, {
    required String fileName,
    String? contentType,
  }) async {
    if (MediaLimits.isAudioVideoExtension(fileName)) {
      final kind = await MediaFileValidator.classifyDownloadedMediaFile(
        XFile(dlFile.path),
        fileName: fileName,
        contentType: contentType,
      );
      if (kind == DownloadedMediaKind.invalid) {
        throw const ServerException('Invalid or unsupported media payload.');
      }
      return;
    }

    final raf = await dlFile.open(mode: FileMode.read);
    final Uint8List header;
    try {
      header = await raf.read(MediaLimits.attachmentValidationHeaderBytes);
    } finally {
      await raf.close();
    }
    final kind = MediaFileValidator.classifyDownloadedBytes(
      header,
      fileName: fileName,
      contentType: contentType,
    );
    if (kind == DownloadedAttachmentKind.invalid) {
      throw const ServerException(
        'Invalid or unsupported offline attachment payload.',
      );
    }
  }

  static Future<Never> rethrowMappedDioError({
    required DioException error,
    required String courseId,
    required CourseCacheSecurityPurger securityPurger,
  }) async {
    final status = error.response?.statusCode;
    final isDeleted400 =
        status == 400 &&
        await _isCourseDeletedStreamError(error.response?.data);
    final parsed = error.response?.data is ResponseBody
        ? null
        : DioErrorParser.parse(error);
    final codeUpper = parsed?.code?.trim().toUpperCase() ?? '';
    final msgLower = parsed?.message.toLowerCase() ?? '';
    final isCourseDeleted =
        isDeleted400 ||
        codeUpper == 'COURSE_DELETED' ||
        codeUpper == 'COURSEDELETED' ||
        msgLower.contains('course has been deleted');

    if (status == 403 || status == 404 || isCourseDeleted) {
      await securityPurger.purgeCourse(courseId);
      throw CourseAccessRevokedException(
        parsed?.message ?? 'Course access revoked.',
        status,
      );
    }

    throw ServerException(
      parsed?.message ?? 'Failed to download offline file.',
      statusCode: status,
      errorCode: parsed?.code,
    );
  }

  static Future<bool> _isCourseDeletedStreamError(dynamic data) async {
    if (data is! ResponseBody) return false;
    try {
      final chunks = <int>[];
      await for (final chunk in data.stream) {
        chunks.addAll(chunk);
        if (chunks.length >= 4096) break;
      }
      final rawText = utf8.decode(chunks, allowMalformed: true);
      final decoded = jsonDecode(rawText);
      if (decoded is! Map) return false;
      final code = (decoded['code'] ?? decoded['errorCode'] ?? '')
          .toString()
          .trim()
          .toUpperCase();
      final msg = (decoded['message'] ?? '').toString().toLowerCase();
      return code == 'COURSE_DELETED' ||
          code == 'COURSEDELETED' ||
          msg.contains('course has been deleted');
    } catch (_) {
      return false;
    }
  }
}
