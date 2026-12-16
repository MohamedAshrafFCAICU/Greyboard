import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_quiz.dart';
import '../entities/course_quiz_inputs.dart';
import '../entities/quiz_grading_inputs.dart';
import '../entities/quiz_submission.dart';

/// 0ms synchronous cache snapshot for Course Quizzes (safe metadata only).
class CourseQuizzesCacheSnapshot extends Equatable {
  final List<CourseQuiz> quizzes;
  final bool isHydrated;

  const CourseQuizzesCacheSnapshot({
    required this.quizzes,
    required this.isHydrated,
  });

  @override
  List<Object?> get props => [quizzes, isHydrated];
}

/// Broadcast cache update emitted whenever a course's cached quizzes mutate.
class CourseQuizzesCacheUpdate extends Equatable {
  final String courseId;
  final List<CourseQuiz> quizzes;

  const CourseQuizzesCacheUpdate({
    required this.courseId,
    required this.quizzes,
  });

  @override
  List<Object?> get props => [courseId, quizzes];
}

/// Pure-Dart repository contract for Course Quizzes (Part B1 & B2).
abstract class ICourseQuizzesRepository {
  CourseQuizzesCacheSnapshot? getCachedQuizzesSync(String courseId);

  /// 0ms synchronous Tier-1 RAM cache lookup strictly for Instructor edit flow.
  QuizDetail? getCachedQuizDetailSync(String courseId, String quizId);

  Stream<CourseQuizzesCacheUpdate> get quizzesUpdates;

  Stream<String> get courseRemovedEvents;

  void resetHydration();

  Future<Either<Failure, List<CourseQuiz>>> getQuizzes(
    String courseId, {
    bool forceRefresh = false,
  });

  /// Fetches full quiz details + questions strictly into Tier-1 RAM (never Hive).
  Future<Either<Failure, QuizDetail>> getQuizDetail(
    String courseId,
    String quizId, {
    bool forceRefresh = false,
    bool useRamCache = false,
  });

  Future<Either<Failure, Unit>> createQuiz(CreateQuizInput input);

  Future<Either<Failure, Unit>> updateQuiz(UpdateQuizInput input);

  Future<Either<Failure, Unit>> deleteQuiz(String courseId, String quizId);

  Future<Either<Failure, Unit>> submitQuiz(SubmitQuizInput input);

  // ---------------------------------------------------------------------------
  // Part B3: Instructor Submissions, Grading, Publish & Tier-1 Proctoring
  // ---------------------------------------------------------------------------

  List<QuizSubmissionListItem>? getCachedQuizSubmissionsSync(
    String courseId,
    String quizId,
  );

  QuizSubmissionDetail? getCachedQuizSubmissionDetailSync(
    String courseId,
    String quizId,
    String submissionId,
  );

  CheatingDetectionReport? getCachedCheatingReportSync(
    String courseId,
    String quizId,
    String submissionId,
  );

  List<ViolationCaptureItem>? getCachedViolationCapturesSync(
    String courseId,
    String quizId,
    String submissionId,
  );

  void clearProctoringSessionCaches(String courseId, String quizId);

  Future<Either<Failure, List<QuizSubmissionListItem>>> getQuizSubmissions(
    String courseId,
    String quizId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, QuizSubmissionDetail>> getQuizSubmissionDetail(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, Unit>> gradeQuestionAnswer(
    GradeQuizQuestionAnswerInput input,
  );

  Future<Either<Failure, Unit>> gradeQuizSubmission(
    GradeQuizSubmissionInput input,
  );

  Future<Either<Failure, Unit>> publishQuizGrades(
    String courseId,
    String quizId,
  );

  Future<Either<Failure, CheatingDetectionReport>> getCheatingDetectionReport(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, List<ViolationCaptureItem>>> getViolationCaptures(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, Uint8List>> getViolationCaptureBytes(
    String courseId,
    String quizId,
    String fileName,
  );
}
