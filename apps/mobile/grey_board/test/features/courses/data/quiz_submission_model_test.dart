import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/courses/data/models/quiz_submission_model.dart';
import 'package:grey_board/features/courses/domain/entities/assignment_submission.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz.dart';

void main() {
  group('QuizSubmission models', () {
    test(
      'QuizSubmissionListItemModel parses PascalCase/camelCase and UTC Z',
      () {
        final model = QuizSubmissionListItemModel.fromJson(const {
          'SubmissionId': 'sub-1',
          'StudentFullName': 'Sara Hassan',
          'StudentIdInCourse': 'S202301',
          'SubmissionDateTime': '2026-12-10T14:30:00',
          'GradingStatus': 'Graded',
        });

        expect(model.submissionId, 'sub-1');
        expect(model.studentFullName, 'Sara Hassan');
        expect(model.studentIdInCourse, 'S202301');
        expect(model.submissionDateTime.isUtc, isTrue);
        expect(model.gradingStatus, GradingStatus.graded);
        expect(model.isGraded, isTrue);
      },
    );

    test('QuizSubmissionDetailModel parses MCQ and Written questions sorted by OrderIndex', () {
      final model = QuizSubmissionDetailModel.fromJson(const {
        'submissionId': 'sub-2',
        'studentFullName': 'Omar Tarek',
        'studentIdInCourse': '',
        'submissionDateTime': '2026-12-10T15:00:00Z',
        'totalScore': 5.0,
        'quizTotalPoints': 15.0,
        'gradingStatus': 'Pending',
        'questions': [
          {
            'questionId': 'q-written',
            'orderIndex': 1,
            'questionType': 'Written',
            'points': 10,
            'questionText': 'Explain BFS',
            'correctAnswer': 'Queue traversal',
            'studentAnswer': {
              'answerId': 'ans-2',
              'textAnswer': 'Uses a queue',
            },
          },
          {
            'questionId': 'q-mcq',
            'orderIndex': 0,
            'questionType': 'MCQ',
            'points': 5,
            'questionText': '2+2?',
            'correctOptionIndex': 1,
            'options': [
              {
                'optionId': 'o2',
                'orderIndex': 1,
                'optionText': '4',
                'isCorrect': true,
              },
              {
                'optionId': 'o1',
                'orderIndex': 0,
                'optionText': '3',
                'isCorrect': false,
              },
            ],
            'studentAnswer': {
              'answerId': 'ans-1',
              'chosenOptionIndex': 1,
              'isCorrect': true,
              'score': 5,
            },
            'score': 5,
          },
        ],
      });

      expect(model.studentIdInCourse, isNull);
      expect(model.totalScore, 5.0);
      expect(model.quizTotalPoints, 15.0);
      expect(model.questions.length, 2);
      expect(model.questions[0].questionId, 'q-mcq');
      expect(model.questions[0].questionType, QuizQuestionType.mcq);
      expect(model.questions[0].options[0].orderIndex, 0);
      expect(model.questions[0].options[1].isCorrect, isTrue);
      expect(model.questions[1].questionId, 'q-written');
      expect(model.questions[1].questionType, QuizQuestionType.written);
      expect(model.questions[1].studentAnswer?.answerId, 'ans-2');
      expect(model.questions[1].score, isNull);
    });

    test('CheatingDetectionReportModel and ViolationCaptureItemModel parse cleanly', () {
      final report = CheatingDetectionReportModel.fromJson(const {
        'submissionId': 'sub-9',
        'studentFullName': 'Nour Ali',
        'riskScore': 72.5,
        'suspiciousBehavior': '[{"type":"GAZE_AWAY","count":3}]',
        'detectedObjects': '[]',
        'reportJson': '{"summary":{"total_violations":3}}',
      });
      expect(report.riskScore, 72.5);
      expect(report.studentIdInCourse, isNull);

      final capture = ViolationCaptureItemModel.fromJson(const {
        'fileName': 'sub-9_GAZE_AWAY_001.jpg',
        'violationType': 'GAZE_AWAY',
        'fileSizeBytes': 12345,
        'downloadUrl': '/api/courses/c1/quizzes/q1/violation-captures/sub-9_GAZE_AWAY_001.jpg',
      });
      expect(capture.fileName, 'sub-9_GAZE_AWAY_001.jpg');
      expect(capture.violationType, 'GAZE_AWAY');
      expect(capture.fileSizeBytes, 12345);
    });
  });
}
