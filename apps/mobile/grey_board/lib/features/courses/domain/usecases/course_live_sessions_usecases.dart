import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_live_session.dart';
import '../repositories/i_course_live_sessions_repository.dart';

class GetCourseLiveSessionsUseCase {
  final ICourseLiveSessionsRepository repository;

  const GetCourseLiveSessionsUseCase(this.repository);

  Future<Either<Failure, List<CourseLiveSession>>> call(
    String courseId, {
    bool forceRefresh = false,
  }) => repository.getLiveSessions(courseId, forceRefresh: forceRefresh);
}

class CreateLiveSessionUseCase {
  final ICourseLiveSessionsRepository repository;

  const CreateLiveSessionUseCase(this.repository);

  Future<Either<Failure, CourseLiveSession>> call(
    CreateLiveSessionInput input,
  ) => repository.createLiveSession(input);
}

class StartLiveSessionUseCase {
  final ICourseLiveSessionsRepository repository;

  const StartLiveSessionUseCase(this.repository);

  Future<Either<Failure, CourseLiveSession>> call(
    String courseId,
    String sessionId,
  ) => repository.startLiveSession(courseId, sessionId);
}

class EndLiveSessionUseCase {
  final ICourseLiveSessionsRepository repository;

  const EndLiveSessionUseCase(this.repository);

  Future<Either<Failure, CourseLiveSession>> call(
    String courseId,
    String sessionId,
  ) => repository.endLiveSession(courseId, sessionId);
}

class DeleteLiveSessionUseCase {
  final ICourseLiveSessionsRepository repository;

  const DeleteLiveSessionUseCase(this.repository);

  Future<Either<Failure, Unit>> call(String courseId, String sessionId) =>
      repository.deleteLiveSession(courseId, sessionId);
}

class JoinLiveSessionUseCase {
  final ICourseLiveSessionsRepository repository;

  const JoinLiveSessionUseCase(this.repository);

  Future<Either<Failure, JoinLiveSessionInfo>> call(
    String courseId,
    String sessionId,
  ) => repository.joinLiveSession(courseId, sessionId);
}

class ReportLiveSessionViolationUseCase {
  final ICourseLiveSessionsRepository repository;

  const ReportLiveSessionViolationUseCase(this.repository);

  Future<Either<Failure, Unit>> call(ReportLiveSessionViolationInput input) =>
      repository.reportViolation(input);
}

class GetLiveSessionViolationsUseCase {
  final ICourseLiveSessionsRepository repository;

  const GetLiveSessionViolationsUseCase(this.repository);

  Future<Either<Failure, List<LiveSessionViolation>>> call(
    String courseId,
    String sessionId, {
    bool forceRefresh = false,
  }) =>
      repository.getViolations(courseId, sessionId, forceRefresh: forceRefresh);
}
