import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/network/course_forbidden_classifier.dart';

void main() {
  group('CourseForbiddenClassifier.classify', () {
    test('detects DEVICE_LOCKED from errorCode or backend message on 403', () {
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 403,
          errorCode: 'DeviceLocked',
        ),
        CourseForbiddenClassifier.deviceLockedCode,
      );
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 403,
          message:
              'This course is locked to the device registered when you joined.',
        ),
        CourseForbiddenClassifier.deviceLockedCode,
      );
    });

    test('detects DEVICE_ID_REQUIRED on both 403 and 422', () {
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 422,
          errorCode: 'DeviceIdRequired',
          message: 'Device ID is required.',
        ),
        CourseForbiddenClassifier.deviceIdRequiredCode,
      );
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 403,
          message: 'This course is restricted to a single registered device. Device identification is required.',
        ),
        CourseForbiddenClassifier.deviceIdRequiredCode,
      );
    });

    test('detects DOWNLOAD_DISABLED on 403', () {
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 403,
          errorCode: 'DOWNLOAD_DISABLED',
        ),
        CourseForbiddenClassifier.downloadDisabledCode,
      );
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 403,
          message: 'Downloading this file has been disabled by the instructor.',
        ),
        CourseForbiddenClassifier.downloadDisabledCode,
      );
    });

    test('detects PROTECTED_CLIENT_REQUIRED on 403', () {
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 403,
          errorCode: 'ProtectedClientRequired',
        ),
        CourseForbiddenClassifier.protectedClientRequiredCode,
      );
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 403,
          message: 'This file is protected against screen capture and can only be opened in the Greyboard Desktop App or Greyboard Mobile App.',
        ),
        CourseForbiddenClassifier.protectedClientRequiredCode,
      );
    });

    test('returns null for genuine revocation or non-403/422 statuses', () {
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 403,
          message: 'You are not enrolled in this course.',
        ),
        isNull,
      );
      expect(
        CourseForbiddenClassifier.classify(
          statusCode: 404,
          errorCode: 'DEVICE_LOCKED',
        ),
        isNull,
      );
    });
  });

  group('CourseForbiddenClassifier.isNonRevocationForbidden', () {
    test('returns true only for non-revocation 403 responses', () {
      expect(
        CourseForbiddenClassifier.isNonRevocationForbidden(
          statusCode: 403,
          message: 'Locked to the device you registered.',
        ),
        isTrue,
      );
      expect(
        CourseForbiddenClassifier.isNonRevocationForbidden(
          statusCode: 403,
          message: 'Access revoked.',
        ),
        isFalse,
      );
      expect(
        CourseForbiddenClassifier.isNonRevocationForbidden(
          statusCode: 422,
          errorCode: 'DeviceIdRequired',
        ),
        isFalse,
      );
    });
  });

  group('CourseForbiddenClassifier.extractStreamError', () {
    test(
      'decodes JSON message, code, and CourseDeleted flag from stream',
      () async {
        final lockedBody = ResponseBody(
          Stream<Uint8List>.fromIterable([
            Uint8List.fromList(
              utf8.encode(
                jsonEncode({
                  'errorCode': 'DEVICE_LOCKED',
                  'message': 'This course is locked to the device.',
                }),
              ),
            ),
          ]),
          403,
        );
        final lockedParsed = await CourseForbiddenClassifier.extractStreamError(
          lockedBody,
        );
        expect(lockedParsed.code, 'DEVICE_LOCKED');
        expect(lockedParsed.message, 'This course is locked to the device.');
        expect(lockedParsed.isCourseDeleted, isFalse);

        final deletedBody = ResponseBody(
          Stream<Uint8List>.fromIterable([
            Uint8List.fromList(
              utf8.encode(
                jsonEncode({
                  'errorCode': 'CourseDeleted',
                  'message': 'Course deleted.',
                }),
              ),
            ),
          ]),
          400,
        );
        final deletedParsed =
            await CourseForbiddenClassifier.extractStreamError(deletedBody);
        expect(deletedParsed.code, 'CourseDeleted');
        expect(deletedParsed.isCourseDeleted, isTrue);
      },
    );
  });
}
