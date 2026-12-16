import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/features/courses/data/models/course_quiz_model.dart';
import 'package:grey_board/features/courses/domain/entities/course_quiz.dart';

void main() {
  group('CourseQuizModel & QuizDetailModel', () {
    test('fromJson parses UTC timestamps without trailing Z, localized fields, enums, and server-truth isPublished', () {
      final model = CourseQuizModel.fromJson(
        const <String, dynamic>{
          'id': 'q-1',
          'courseId': 'c-1',
          'title': 'Midterm Quiz',
          'titleAr': 'اختبار منتصف الفصل',
          'description': 'Covers Consensus.',
          'descriptionAr': 'يغطي الإجماع.',
          'startDateTime': '2026-12-28T10:00:00',
          'durationMinutes': 45,
          'totalPoints': 30,
          'numberOfQuestions': 3,
          'quizType': 2,
          'enableAutoGradingForWrittenQuestions': true,
          'enableCheatDetection': true,
          'isPublished': true,
          'status': 'Launched',
          'displayStatus': 'Active',
          'submissionStatus': 'Pending',
          'createdOn': '2026-12-01T08:00:00Z',
        },
        fallbackCourseId: 'fallback-c',
        isArabic: true,
      );

      expect(model.id, 'q-1');
      expect(model.courseId, 'c-1');
      expect(model.title, 'اختبار منتصف الفصل');
      expect(model.description, 'يغطي الإجماع.');
      expect(model.startDateTime, DateTime.utc(2026, 12, 28, 10, 0));
      expect(model.startDateTime.isUtc, isTrue);
      expect(model.durationMinutes, 45);
      expect(model.totalPoints, 30.0);
      expect(model.numberOfQuestions, 3);
      expect(model.quizType, QuizType.both);
      expect(model.enableAutoGradingForWrittenQuestions, isTrue);
      expect(model.enableCheatDetection, isTrue);
      expect(model.isPublished, isTrue);
      expect(model.status, QuizStatus.launched);
      expect(model.displayStatus, QuizDisplayStatus.active);
      expect(model.submissionStatus, QuizSubmissionStatus.pending);
    });

    test('toLocalJson strictly omits questions, options, correctOptionIndex, and correctAnswer and roundtrips safely', () {
      final original = CourseQuizModel(
        id: 'q-2',
        courseId: 'c-1',
        title: 'Safe Metadata Quiz',
        description: 'Only metadata stored locally.',
        startDateTime: DateTime.utc(2026, 12, 29, 12, 0),
        durationMinutes: 20,
        totalPoints: 10,
        numberOfQuestions: 2,
        quizType: QuizType.mcqOnly,
        enableAutoGradingForWrittenQuestions: false,
        enableCheatDetection: true,
        isPublished: true,
        status: QuizStatus.pending,
        displayStatus: QuizDisplayStatus.upcoming,
        submissionStatus: QuizSubmissionStatus.pending,
        createdOn: DateTime.utc(2026, 12, 2, 9, 0),
      );

      final localJson = original.toLocalJson();
      expect(localJson.containsKey('questions'), isFalse);
      expect(localJson.containsKey('options'), isFalse);
      expect(localJson.containsKey('correctOptionIndex'), isFalse);
      expect(localJson.containsKey('correctAnswer'), isFalse);

      final restored = CourseQuizModel.fromLocalJson(localJson);
      expect(restored, isNotNull);
      expect(restored!.toEntity(), original.toEntity());
      expect(restored.isPublished, isTrue);

      expect(
        CourseQuizModel.fromLocalJson({...localJson, '_schemaVersion': 99}),
        isNull,
      );
    });

    test('QuizDetailModel.fromJson sorts questions and options by orderIndex in RAM only', () {
      final detail = QuizDetailModel.fromJson(const <String, dynamic>{
        'id': 'q-3',
        'title': 'Detail Quiz',
        'startDateTime': '2026-12-28T10:00:00Z',
        'durationMinutes': 30,
        'totalPoints': 15,
        'numberOfQuestions': 2,
        'quizType': 2,
        'enableAutoGradingForWrittenQuestions': false,
        'enableCheatDetection': true,
        'isPublished': false,
        'status': 'Pending',
        'randomizeQuestions': true,
        'showCorrectAnswers': true,
        'createdOn': '2026-12-01T08:00:00Z',
        'questions': [
          <String, dynamic>{
            'id': 'qq-2',
            'orderIndex': 1,
            'questionType': 1,
            'points': 10,
            'questionText': 'Explain Raft.',
            'correctAnswer': 'Leader election & log replication.',
          },
          <String, dynamic>{
            'id': 'qq-1',
            'orderIndex': 0,
            'questionType': 0,
            'points': 5,
            'questionText': 'What is CAP?',
            'attachmentPath': '/uploads/cap.png',
            'correctOptionIndex': 1,
            'options': [
              <String, dynamic>{
                'id': 'opt-b',
                'orderIndex': 1,
                'optionText': 'Theorem',
                'isCorrect': true,
              },
              <String, dynamic>{
                'id': 'opt-a',
                'orderIndex': 0,
                'optionText': 'Protocol',
                'isCorrect': false,
              },
            ],
          },
        ],
      }, fallbackCourseId: 'c-1');

      expect(detail.randomizeQuestions, isTrue);
      expect(detail.showCorrectAnswers, isTrue);
      expect(detail.questions, hasLength(2));
      expect(detail.questions.first.id, 'qq-1');
      expect(detail.questions.first.attachmentPath, '/uploads/cap.png');
      expect(detail.questions.first.options.first.optionText, 'Protocol');
      expect(detail.questions.first.options.last.isCorrect, isTrue);
      expect(detail.questions.last.id, 'qq-2');
      expect(
        detail.questions.last.correctAnswer,
        'Leader election & log replication.',
      );
    });
  });
}
