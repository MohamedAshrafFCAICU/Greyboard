import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../entities/course_live_session.dart';

/// 0ms synchronous cache snapshot for Course Live Sessions (safe metadata only).
class CourseLiveSessionsCacheSnapshot extends Equatable {
  final List<CourseLiveSession> sessions;
  final bool isHydrated;

  const CourseLiveSessionsCacheSnapshot({
    required this.sessions,
    required this.isHydrated,
  });

  @override
  List<Object?> get props => [sessions, isHydrated];
}

/// Broadcast cache update emitted whenever a course's cached live sessions mutate.
class CourseLiveSessionsCacheUpdate extends Equatable {
  final String courseId;
  final List<CourseLiveSession> sessions;

  const CourseLiveSessionsCacheUpdate({
    required this.courseId,
    required this.sessions,
  });

  @override
  List<Object?> get props => [courseId, sessions];
}

/// Pure-Dart repository contract for Course Live Sessions.
///
/// Safe session metadata uses Tier-2/3 encrypted Hive SWR; Jitsi room JWTs and
/// violation logs remain strictly Tier-1 RAM-only.
abstract class ICourseLiveSessionsRepository {
  CourseLiveSessionsCacheSnapshot? getCachedLiveSessionsSync(String courseId);

  List<LiveSessionViolation>? getCachedViolationsSync(
    String courseId,
    String sessionId,
  );

  Stream<CourseLiveSessionsCacheUpdate> get liveSessionsUpdates;

  Stream<String> get courseRemovedEvents;

  void resetHydration();

  Future<Either<Failure, List<CourseLiveSession>>> getLiveSessions(
    String courseId, {
    bool forceRefresh = false,
  });

  Future<Either<Failure, CourseLiveSession>> createLiveSession(
    CreateLiveSessionInput input,
  );

  Future<Either<Failure, CourseLiveSession>> startLiveSession(
    String courseId,
    String sessionId,
  );

  Future<Either<Failure, CourseLiveSession>> endLiveSession(
    String courseId,
    String sessionId,
  );

  Future<Either<Failure, Unit>> deleteLiveSession(
    String courseId,
    String sessionId,
  );

  Future<Either<Failure, JoinLiveSessionInfo>> joinLiveSession(
    String courseId,
    String sessionId,
  );

  Future<Either<Failure, Unit>> reportViolation(
    ReportLiveSessionViolationInput input,
  );

  Future<Either<Failure, List<LiveSessionViolation>>> getViolations(
    String courseId,
    String sessionId, {
    bool forceRefresh = false,
  });
}
