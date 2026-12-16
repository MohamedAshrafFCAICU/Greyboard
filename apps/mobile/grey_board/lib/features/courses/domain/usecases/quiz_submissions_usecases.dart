import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/quiz_grading_inputs.dart';
import '../entities/quiz_submission.dart';
import '../repositories/i_course_quizzes_repository.dart';

class GetQuizSubmissionsUseCase {
  final ICourseQuizzesRepository repository;

  const GetQuizSubmissionsUseCase(this.repository);

  Future<Either<Failure, List<QuizSubmissionListItem>>> call(
    String courseId,
    String quizId, {
    bool forceRefresh = false,
  }) => repository.getQuizSubmissions(
    courseId,
    quizId,
    forceRefresh: forceRefresh,
  );
}

class GetQuizSubmissionDetailUseCase {
  final ICourseQuizzesRepository repository;

  const GetQuizSubmissionDetailUseCase(this.repository);

  Future<Either<Failure, QuizSubmissionDetail>> call(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) => repository.getQuizSubmissionDetail(
    courseId,
    quizId,
    submissionId,
    forceRefresh: forceRefresh,
  );
}

class GradeQuizQuestionAnswerUseCase {
  final ICourseQuizzesRepository repository;

  const GradeQuizQuestionAnswerUseCase(this.repository);

  Future<Either<Failure, Unit>> call(GradeQuizQuestionAnswerInput input) =>
      repository.gradeQuestionAnswer(input);
}

class GradeQuizSubmissionUseCase {
  final ICourseQuizzesRepository repository;

  const GradeQuizSubmissionUseCase(this.repository);

  Future<Either<Failure, Unit>> call(GradeQuizSubmissionInput input) =>
      repository.gradeQuizSubmission(input);
}

class PublishQuizGradesUseCase {
  final ICourseQuizzesRepository repository;

  const PublishQuizGradesUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId, String quizId) =>
      repository.publishQuizGrades(courseId, quizId);
}

class GetCheatingDetectionReportUseCase {
  final ICourseQuizzesRepository repository;

  const GetCheatingDetectionReportUseCase(this.repository);

  Future<Either<Failure, CheatingDetectionReport>> call(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) => repository.getCheatingDetectionReport(
    courseId,
    quizId,
    submissionId,
    forceRefresh: forceRefresh,
  );
}

class GetViolationCapturesUseCase {
  final ICourseQuizzesRepository repository;

  const GetViolationCapturesUseCase(this.repository);

  Future<Either<Failure, List<ViolationCaptureItem>>> call(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) => repository.getViolationCaptures(
    courseId,
    quizId,
    submissionId,
    forceRefresh: forceRefresh,
  );
}

class GetViolationCaptureBytesUseCase {
  final ICourseQuizzesRepository repository;

  const GetViolationCaptureBytesUseCase(this.repository);

  Future<Either<Failure, Uint8List>> call(
    String courseId,
    String quizId,
    String fileName,
  ) => repository.getViolationCaptureBytes(courseId, quizId, fileName);
}
