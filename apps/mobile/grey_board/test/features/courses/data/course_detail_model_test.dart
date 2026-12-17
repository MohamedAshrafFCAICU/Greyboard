import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/courses/data/models/course_detail_model.dart';
import 'package:grey_board/features/courses/data/models/course_summary_model.dart';
import 'package:grey_board/features/courses/domain/entities/course_enums.dart';

void main() {
  group('CourseDetailModel & CourseSummaryModel serialization', () {
    test('CourseDetailModel parses allowDownloads, status, and idGenType and round-trips locally', () {
      final model = CourseDetailModel.fromJson({
        'courseId': 'c1',
        'courseName': 'Distributed Systems',
        'generatedCode': 'DS2026XY',
        'numberOfStudentsEnrolled': 42,
        'allowWaitlist': true,
        'visibility': 'Public',
        'userRole': 'Creator',
        'status': 'Archived',
        'idGenType': 'Auto',
        'allowDownloads': true,
        'restrictToSingleDevice': true,
      });

      expect(model.allowDeviceDownload, isTrue);
      expect(model.restrictToSingleDevice, isTrue);
      expect(model.isArchived, isTrue);
      expect(model.idGenType, equals(StudentIdGenerationType.auto));
      expect(model.visibility, equals(CourseVisibility.public));
      expect(model.userRole, equals(CourseUserRole.creator));

      final restored = CourseDetailModel.fromLocalJson(model.toLocalJson())!;
      expect(restored.allowDeviceDownload, isTrue);
      expect(restored.restrictToSingleDevice, isTrue);
      expect(restored.isArchived, isTrue);
      expect(restored.idGenType, equals(StudentIdGenerationType.auto));

      // Explicit isArchived: false is overridden when status indicates Archived.
      final statusFallback = CourseDetailModel.fromJson({
        'courseId': 'c2',
        'courseName': 'Networks',
        'generatedCode': 'NET01',
        'numberOfStudentsEnrolled': 10,
        'allowWaitlist': false,
        'visibility': 'Private',
        'status': 1,
        'idGenType': 0,
      });
      expect(statusFallback.isArchived, isTrue);
      expect(statusFallback.allowDeviceDownload, isFalse);
      expect(statusFallback.restrictToSingleDevice, isFalse);
      expect(statusFallback.idGenType, equals(StudentIdGenerationType.manual));
    });

    test('CourseSummaryModel parses allowDownloads, status, and idGenType and round-trips locally', () {
      final summary = CourseSummaryModel.fromJson({
        'courseId': 'c1',
        'courseName': 'Algorithms',
        'numberOfStudentsEnrolled': 80,
        'userRole': 'Student',
        'status': 'Archived',
        'idGenType': 1,
        'allowDownloads': true,
        'restrictToSingleDevice': true,
      });

      expect(summary.allowDeviceDownload, isTrue);
      expect(summary.restrictToSingleDevice, isTrue);
      expect(summary.isArchived, isTrue);
      expect(summary.idGenType, equals(StudentIdGenerationType.auto));

      final restored = CourseSummaryModel.fromLocalJson(summary.toLocalJson())!;
      expect(restored.allowDeviceDownload, isTrue);
      expect(restored.restrictToSingleDevice, isTrue);
      expect(restored.isArchived, isTrue);
      expect(restored.idGenType, equals(StudentIdGenerationType.auto));
    });
  });
}
