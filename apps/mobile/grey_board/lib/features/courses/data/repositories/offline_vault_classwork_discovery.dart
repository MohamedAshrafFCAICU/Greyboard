import 'package:dartz/dartz.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/offline_vault_entities.dart';
import '../../domain/repositories/i_course_assignments_repository.dart';
import '../../domain/repositories/i_course_calendar_repository.dart';
import '../../domain/repositories/i_course_live_sessions_repository.dart';
import '../../domain/repositories/i_course_quizzes_repository.dart';
import '../../domain/repositories/i_course_repository.dart';
import 'offline_vault_discovery_helper.dart';

/// Output of offline Classwork discovery: shared assignment prompt attachments
/// eligible for `.gbenc` encryption plus safe assignment + quiz metadata count.
class ClassworkDiscoveryResult {
  final List<VaultTargetItem> targets;
  final int metadataCount;

  const ClassworkDiscoveryResult({
    required this.targets,
    required this.metadataCount,
  });
}

/// Discovers and hydrates safe Classwork (`Assignments` + `Quizzes`) and course
/// schedule metadata for offline viewing while enforcing Tier-1 security locks.
///
/// Strictly **never** fetches or persists quiz questions/answers, proctoring
/// reports/captures, student submission binaries, Jitsi JWTs, or violation logs.
class OfflineVaultClassworkDiscovery {
  static const int _maxBatchConcurrency = 3;

  const OfflineVaultClassworkDiscovery._();

  static Future<Either<Failure, ClassworkDiscoveryResult>>
  discoverClassworkTargets({
    required String courseId,
    required bool isInstructorOrCreator,
    required ICourseAssignmentsRepository assignmentsRepository,
    required ICourseQuizzesRepository quizzesRepository,
    OfflineSyncCancelSignal? cancelSignal,
  }) async {
    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    final listResult = await assignmentsRepository.getAssignments(
      courseId,
      forceRefresh: true,
    );
    List<CourseAssignment>? assignments;
    Failure? listFailure;
    listResult.fold((f) => listFailure = f, (items) => assignments = items);

    if (listFailure is CourseAccessRevokedFailure) {
      return Left(listFailure!);
    }
    if (assignments == null) {
      final cached = assignmentsRepository.getCachedAssignmentsSync(courseId);
      if (cached == null) {
        return Left(listFailure ?? const ServerFailure());
      }
      assignments = cached.assignments;
    }

    final hydratedAssignments = <CourseAssignment>[];
    for (var i = 0; i < assignments!.length; i += _maxBatchConcurrency) {
      if (cancelSignal?.isCancelled == true) {
        return const Left(OfflineVaultCancelledFailure());
      }
      final end = (i + _maxBatchConcurrency).clamp(0, assignments!.length);
      final batch = assignments!.sublist(i, end);

      final batchOutcomes = await Future.wait(
        batch.map(
          (assignment) => _hydrateAssignmentItem(
            courseId: courseId,
            assignment: assignment,
            isInstructorOrCreator: isInstructorOrCreator,
            assignmentsRepository: assignmentsRepository,
          ),
        ),
      );

      for (final outcome in batchOutcomes) {
        if (outcome.revokedFailure != null) {
          return Left(outcome.revokedFailure!);
        }
        hydratedAssignments.add(outcome.assignment);
      }
    }

    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    final quizzesResult = await quizzesRepository.getQuizzes(
      courseId,
      forceRefresh: true,
    );
    List<CourseQuiz>? quizzes;
    Failure? quizzesFailure;
    quizzesResult.fold((f) => quizzesFailure = f, (items) => quizzes = items);

    if (quizzesFailure is CourseAccessRevokedFailure) {
      return Left(quizzesFailure!);
    }
    if (quizzes == null) {
      final cachedQuizzes = quizzesRepository.getCachedQuizzesSync(courseId);
      if (cachedQuizzes == null) {
        return Left(quizzesFailure ?? const ServerFailure());
      }
      quizzes = cachedQuizzes.quizzes;
    }

    final targets = <VaultTargetItem>[];
    final seenIds = <String>{};
    for (final assignment in hydratedAssignments) {
      final attachments =
          assignment.attachments ?? const <AssignmentAttachment>[];
      for (final att in attachments) {
        if (!seenIds.add(att.id)) continue;
        targets.add(
          VaultTargetItem(
            itemId: att.id,
            scope: OfflineVaultTab.classwork.scopeSegment,
            endpointPath: ApiConstants.assignmentAttachmentDownload(
              courseId,
              assignment.id,
              att.id,
            ),
            fileName: att.fileName,
            fileExtension: att.fileExtension,
            fileSizeBytes: att.fileSize,
          ),
        );
      }
    }

    return Right(
      ClassworkDiscoveryResult(
        targets: targets,
        metadataCount: hydratedAssignments.length + quizzes!.length,
      ),
    );
  }

  static Future<({CourseAssignment assignment, Failure? revokedFailure})>
  _hydrateAssignmentItem({
    required String courseId,
    required CourseAssignment assignment,
    required bool isInstructorOrCreator,
    required ICourseAssignmentsRepository assignmentsRepository,
  }) async {
    var resolved = assignment;
    final detailResult = await assignmentsRepository.getAssignmentDetail(
      courseId,
      assignment.id,
    );
    Failure? revokedFailure;
    detailResult.fold((failure) {
      if (failure is CourseAccessRevokedFailure) {
        revokedFailure = failure;
      }
    }, (detail) => resolved = detail);
    if (revokedFailure != null) {
      return (assignment: resolved, revokedFailure: revokedFailure);
    }

    if (!isInstructorOrCreator) {
      final subResult = await assignmentsRepository.getMySubmission(
        courseId,
        assignment.id,
        forceRefresh: true,
      );
      subResult.fold((failure) {
        if (failure is CourseAccessRevokedFailure) {
          revokedFailure = failure;
        }
      }, (_) {});
    }

    return (assignment: resolved, revokedFailure: revokedFailure);
  }

  /// Passively refreshes safe Tier-2 course/calendar/live-session metadata.
  /// Propagates [CourseAccessRevokedFailure] and [OfflineVaultCancelledFailure];
  /// tolerates passive connectivity/non-fatal errors without aborting sync.
  static Future<Either<Failure, Unit>> syncSafeCourseMetadata({
    required String courseId,
    required ICourseRepository courseRepository,
    ICourseCalendarRepository? calendarRepository,
    ICourseLiveSessionsRepository? liveSessionsRepository,
    OfflineSyncCancelSignal? cancelSignal,
  }) async {
    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    final courseRes = await courseRepository.getCourseDetail(
      courseId,
      forceRefresh: true,
    );
    final courseRevoked = _extractRevoked(courseRes);
    if (courseRevoked != null) return Left(courseRevoked);

    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    if (calendarRepository != null) {
      final calRes = await calendarRepository.getCourseEvents(
        courseId,
        forceRefresh: true,
      );
      final calRevoked = _extractRevoked(calRes);
      if (calRevoked != null) return Left(calRevoked);
    }

    if (cancelSignal?.isCancelled == true) {
      return const Left(OfflineVaultCancelledFailure());
    }

    if (liveSessionsRepository != null) {
      final liveRes = await liveSessionsRepository.getLiveSessions(
        courseId,
        forceRefresh: true,
      );
      final liveRevoked = _extractRevoked(liveRes);
      if (liveRevoked != null) return Left(liveRevoked);
    }

    return const Right(unit);
  }

  static CourseAccessRevokedFailure? _extractRevoked<T>(
    Either<Failure, T> result,
  ) => result.fold(
    (failure) => failure is CourseAccessRevokedFailure ? failure : null,
    (_) => null,
  );
}
