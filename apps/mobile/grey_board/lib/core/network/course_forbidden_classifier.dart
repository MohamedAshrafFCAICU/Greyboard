import 'dart:convert';

import 'package:dio/dio.dart';

/// Pure classifier separating non-revocation device-lock / content-restriction
/// `403` (and `422 DeviceIdRequired`) responses from genuine course revocation.
///
/// Prevents [CourseCacheSecurityPurger] from falsely wiping local Hive caches
/// or `.gbenc` vaults when a student opens a course from an unbound device or
/// triggers a download/screen-protection guard.
class CourseForbiddenClassifier {
  const CourseForbiddenClassifier._();

  static const String deviceLockedCode = 'DEVICE_LOCKED';
  static const String deviceIdRequiredCode = 'DEVICE_ID_REQUIRED';
  static const String downloadDisabledCode = 'DOWNLOAD_DISABLED';
  static const String protectedClientRequiredCode = 'PROTECTED_CLIENT_REQUIRED';

  /// Returns a canonical machine error code if [statusCode] / [errorCode] /
  /// [message] represents a non-revocation device or material restriction
  /// error, or `null` otherwise.
  static String? classify({
    int? statusCode,
    String? errorCode,
    String? message,
  }) {
    if (statusCode != 403 && statusCode != 422) return null;

    final codeUpper = errorCode?.trim().toUpperCase() ?? '';
    final msgLower = message?.trim().toLowerCase() ?? '';

    if (statusCode == 422) {
      if (codeUpper == deviceIdRequiredCode ||
          codeUpper == 'DEVICEIDREQUIRED' ||
          msgLower.contains('restricted to a single device')) {
        return deviceIdRequiredCode;
      }
      return null;
    }

    if (codeUpper == deviceLockedCode ||
        codeUpper == 'DEVICELOCKED' ||
        msgLower.contains('locked to the device') ||
        (msgLower.contains('access denied') &&
            msgLower.contains('bound device'))) {
      return deviceLockedCode;
    }

    if (codeUpper == deviceIdRequiredCode ||
        codeUpper == 'DEVICEIDREQUIRED' ||
        msgLower.contains('restricted to a single registered device') ||
        msgLower.contains('device identification is required') ||
        msgLower.contains('restricted to a single device')) {
      return deviceIdRequiredCode;
    }

    if (codeUpper == downloadDisabledCode ||
        codeUpper == 'DOWNLOADDISABLED' ||
        msgLower.contains('downloading this file has been disabled')) {
      return downloadDisabledCode;
    }

    if (codeUpper == protectedClientRequiredCode ||
        codeUpper == 'PROTECTEDCLIENTREQUIRED' ||
        msgLower.contains('protected against screen capture') ||
        msgLower.contains('greyboard desktop app or greyboard mobile app')) {
      return protectedClientRequiredCode;
    }

    return null;
  }

  /// True when a `403` error must stay inline instead of purging course caches.
  static bool isNonRevocationForbidden({
    int? statusCode,
    String? errorCode,
    String? message,
  }) =>
      statusCode == 403 &&
      classify(
            statusCode: statusCode,
            errorCode: errorCode,
            message: message,
          ) !=
          null;

  /// Reads up to 4 KB of a [ResponseBody] error stream and decodes JSON map
  /// payloads safely (used by `ResponseType.stream` downloads on `400`/`403`).
  static Future<Map<String, dynamic>?> tryReadResponseBodyJson(
    ResponseBody data,
  ) async {
    try {
      final chunks = <int>[];
      await for (final chunk in data.stream) {
        chunks.addAll(chunk);
        if (chunks.length >= 4096) break;
      }
      if (chunks.isEmpty) return null;
      final rawText = utf8.decode(chunks, allowMalformed: true);
      final decoded = jsonDecode(rawText);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Extracts `(message, code, isCourseDeleted)` from a streamed error body.
  static Future<({String? message, String? code, bool isCourseDeleted})>
  extractStreamError(ResponseBody data) async {
    final json = await tryReadResponseBodyJson(data);
    if (json == null) {
      return (message: null, code: null, isCourseDeleted: false);
    }
    final rawCode =
        (json['code'] ?? json['Code'] ?? json['errorCode'] ?? json['ErrorCode'])
            ?.toString()
            .trim();
    final rawMsg =
        (json['message'] ?? json['Message'] ?? json['detail'] ?? json['Detail'])
            ?.toString()
            .trim();
    final codeUpper = rawCode?.toUpperCase() ?? '';
    final msgLower = rawMsg?.toLowerCase() ?? '';
    final isCourseDeleted =
        codeUpper == 'COURSE_DELETED' ||
        codeUpper == 'COURSEDELETED' ||
        msgLower.contains('course has been deleted');

    return (
      message: (rawMsg != null && rawMsg.isNotEmpty) ? rawMsg : null,
      code: (rawCode != null && rawCode.isNotEmpty) ? rawCode : null,
      isCourseDeleted: isCourseDeleted,
    );
  }
}
