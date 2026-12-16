import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/courses/data/models/assignment_submission_model.dart';
import 'package:grey_board/features/courses/data/models/course_assignment_model.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/course_assignment.dart';

void main() {
  group('CourseAssignmentModel', () {
    test('fromJson parses UTC timestamps without trailing Z, localized fields, and attachments', () {
      final model = CourseAssignmentModel.fromJson(
        const <String, dynamic>{
          'id': 'asgn-1',
          'courseId': 'c-1',
          'title': 'Consensus Lab',
          'titleAr': 'معمل الإجماع',
          'instructions': 'Implement Raft log replication.',
          'instructionsAr': 'نفذ تكرار سجل رافت.',
          'maxPoints': 100,
          'dueDate': '2026-12-28T23:59:00',
          'status': 'Launched',
          'allowLateSubmission': true,
          'latePenaltyPercentagePerDay': 10.5,
          'latePenaltyDurationDays': 3,
          'checkPlagiarism': true,
          'plagiarismRiskThreshold': 25,
          'isAutoGraded': false,
          'attachmentCount': 1,
          'submissionCount': 14,
          'createdOn': '2026-12-01T10:00:00Z',
          'attachments': [
            <String, dynamic>{
              'id': 'att-1',
              'fileName': 'raft_spec.pdf',
              'fileExtension': 'pdf',
              'fileSize': 204800,
              'createdOn': '2026-12-01T10:01:00',
            },
          ],
        },
        fallbackCourseId: 'fallback-course',
        isArabic: true,
      );

      expect(model.id, 'asgn-1');
      expect(model.courseId, 'c-1');
      expect(model.title, 'معمل الإجماع');
      expect(model.instructions, 'نفذ تكرار سجل رافت.');
      expect(model.maxPoints, 100.0);
      expect(model.dueDate, DateTime.utc(2026, 12, 28, 23, 59));
      expect(model.dueDate.isUtc, isTrue);
      expect(model.status, AssignmentStatus.launched);
      expect(model.allowLateSubmission, isTrue);
      expect(model.latePenaltyPercentagePerDay, 10.5);
      expect(model.latePenaltyDurationDays, 3);
      expect(model.checkPlagiarism, isTrue);
      expect(model.plagiarismRiskThreshold, 25.0);
      expect(model.isAutoGraded, isFalse);
      expect(model.attachmentCount, 1);
      expect(model.submissionCount, 14);
      expect(model.attachments, hasLength(1));
      expect(model.attachments!.first.fileName, 'raft_spec.pdf');
      expect(
        model.attachments!.first.createdOn,
        DateTime.utc(2026, 12, 1, 10, 1),
      );
    });

    test('fromJson handles unknown status fallback and preserves null attachments on summary items', () {
      final model = CourseAssignmentModel.fromJson(const <String, dynamic>{
        'id': 'asgn-2',
        'title': 'Summary Only',
        'maxPoints': 20,
        'dueDate': '2026-12-20T12:00:00Z',
        'status': 'UnknownValue',
        'attachmentCount': 2,
      }, fallbackCourseId: 'c-2');

      expect(model.courseId, 'c-2');
      expect(model.status, AssignmentStatus.pending);
      expect(model.attachments, isNull);
      expect(model.attachmentCount, 2);
      expect(model.hasHydratedDetail, isFalse);
    });

    test('toLocalJson -> fromLocalJson roundtrip preserves schema and hydrated attachments', () {
      final original = CourseAssignmentModel(
        id: 'asgn-3',
        courseId: 'c-1',
        title: 'Lab 2',
        instructions: 'Notes',
        maxPoints: 50,
        dueDate: DateTime.utc(2026, 12, 30, 18, 0),
        status: AssignmentStatus.pending,
        allowLateSubmission: true,
        latePenaltyPercentagePerDay: 5,
        latePenaltyDurationDays: 2,
        checkPlagiarism: false,
        isAutoGraded: true,
        attachmentCount: 1,
        submissionCount: 3,
        attachments: [
          AssignmentAttachmentModel(
            id: 'att-9',
            fileName: 'starter.zip',
            fileExtension: 'zip',
            fileSize: 512,
            createdOn: DateTime.utc(2026, 12, 2, 8, 30),
          ),
        ],
        createdOn: DateTime.utc(2026, 12, 2, 8, 0),
      );

      final roundtrip = CourseAssignmentModel.fromLocalJson(
        original.toLocalJson(),
      );
      expect(roundtrip, isNotNull);
      expect(roundtrip!.toEntity(), original.toEntity());

      final stale = original.toLocalJson()..['_schemaVersion'] = 999;
      expect(CourseAssignmentModel.fromLocalJson(stale), isNull);
    });
  });

  group('StudentAssignmentSubmissionModel', () {
    test('fromJson parses nullable grade/gradingStatus/gradedAt and UTC timestamps', () {
      final ungraded = StudentAssignmentSubmissionModel.fromJson(
        const <String, dynamic>{
          'id': 'sub-1',
          'assignmentId': 'asgn-1',
          'studentUserId': 'stu-1',
          'status': 'Submitted',
          'isLate': true,
          'lateDurationMinutes': 45,
          'grade': null,
          'gradingStatus': null,
          'gradedAt': null,
          'createdOn': '2026-12-21T09:15:00',
          'attachments': [
            <String, dynamic>{
              'id': 'satt-1',
              'fileName': 'solution.pdf',
              'fileSize': 1024,
              'createdOn': '2026-12-21T09:15:00Z',
            },
          ],
        },
      );

      expect(ungraded.status, AssignmentSubmissionStatus.submitted);
      expect(ungraded.isLate, isTrue);
      expect(ungraded.lateDurationMinutes, 45);
      expect(ungraded.grade, isNull);
      expect(ungraded.gradingStatus, isNull);
      expect(ungraded.gradedAt, isNull);
      expect(ungraded.attachments, hasLength(1));
      expect(ungraded.attachments.first.fileExtension, 'pdf');
      expect(ungraded.createdOn, DateTime.utc(2026, 12, 21, 9, 15));

      final graded = StudentAssignmentSubmissionModel.fromJson(
        const <String, dynamic>{
          'id': 'sub-2',
          'assignmentId': 'asgn-1',
          'studentUserId': 'stu-1',
          'status': 'Submitted',
          'isLate': false,
          'grade': 92.5,
          'gradingStatus': 'Graded',
          'gradedAt': '2026-12-22T11:00:00Z',
          'attachments': [],
          'createdOn': '2026-12-21T08:00:00Z',
        },
      );

      expect(graded.grade, 92.5);
      expect(graded.gradingStatus, GradingStatus.graded);
      expect(graded.gradedAt, DateTime.utc(2026, 12, 22, 11, 0));

      final roundtrip = StudentAssignmentSubmissionModel.fromLocalJson(
        graded.toLocalJson(),
      );
      expect(roundtrip?.toEntity(), graded.toEntity());
    });
  });
}
