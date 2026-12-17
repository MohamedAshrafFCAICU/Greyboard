import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/course_member.dart';
import '../../domain/entities/course_people_inputs.dart';
import '../../domain/repositories/i_course_people_repository.dart';
import '../../domain/repositories/i_course_repository.dart';
import '../datasources/course_people_local_data_source.dart';
import '../datasources/course_people_remote_data_source.dart';
import '../models/course_member_model.dart';
import 'course_people_cache_helper.dart';

/// Tier-2 Encrypted SWR + Tier-3 Security-Locked repository for Course People.
class CoursePeopleRepositoryImpl implements ICoursePeopleRepository {
  final ICoursePeopleLocalDataSource localDataSource;
  final ICoursePeopleRemoteDataSource remoteDataSource;
  final ICourseRepository courseRepository;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, CoursePeopleSnapshot>>>
  _inFlightLoads = <String, Future<Either<Failure, CoursePeopleSnapshot>>>{};
  final StreamController<CoursePeopleSnapshot> _updatesController =
      StreamController<CoursePeopleSnapshot>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _peoplePurgedSub;
  StreamSubscription<String>? _coursePurgedSub;

  CoursePeopleRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.courseRepository,
    required this.storageService,
    required this.securityPurger,
  }) {
    _peoplePurgedSub = securityPurger.peoplePurgedEvents.listen(
      _onPeoplePurged,
    );
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCoursePurged,
    );
  }

  void _onPeoplePurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _hydratedScopes.removeWhere((s) => s.endsWith('::people::$trimmed'));
    _inFlightLoads.remove(trimmed);
    _emitUpdate(CoursePeopleSnapshot(courseId: trimmed, numberOfStudents: 0));
  }

  void _onCoursePurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _hydratedScopes.removeWhere((s) => s.endsWith('::people::$trimmed'));
    _inFlightLoads.remove(trimmed);
    if (!_courseRemovedController.isClosed) {
      _courseRemovedController.add(trimmed);
    }
  }

  @override
  Stream<CoursePeopleSnapshot> get peopleUpdates => _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  CoursePeopleCacheSnapshot? getCachedPeopleSync(String courseId) =>
      localDataSource.getCachedPeopleSync(courseId);

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightLoads.clear();
  }

  String _scopeKey(String userId, String courseId) =>
      '$userId::people::${courseId.trim()}';

  bool _sessionChanged(String capturedUserId) =>
      capturedUserId.isEmpty || storageService.activeUserId != capturedUserId;

  @override
  Future<Either<Failure, CoursePeopleSnapshot>> getCoursePeople(
    String courseId, {
    bool allowWaitlist = false,
    bool forceRefresh = false,
  }) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, trimmedId);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedPeople(trimmedId);
      if (cached != null) {
        return Future.value(Right(cached));
      }
    }

    if (_inFlightLoads.containsKey(trimmedId)) {
      return _inFlightLoads[trimmedId]!;
    }

    final future = _fetchAndCachePeople(
      courseId: trimmedId,
      capturedUserId: capturedUserId,
      allowWaitlist: allowWaitlist,
    );
    _inFlightLoads[trimmedId] = future;
    return future;
  }

  Future<Either<Failure, CoursePeopleSnapshot>> _fetchAndCachePeople({
    required String courseId,
    required String capturedUserId,
    required bool allowWaitlist,
  }) async {
    try {
      return await _runGuarded(courseId, () async {
        final enrollmentsFuture = remoteDataSource.getCourseEnrollments(
          courseId,
        );
        final waitlistFuture = allowWaitlist
            ? remoteDataSource.getWaitingList(courseId)
            : Future.value(const <WaitingListRequestModel>[]);

        final results = await Future.wait<dynamic>([
          enrollmentsFuture,
          waitlistFuture,
        ]);
        if (_sessionChanged(capturedUserId)) {
          return const Left(CacheFailure('Session changed mid-flight.'));
        }

        final payload = results[0] as CourseEnrollmentsPayloadModel;
        final pending = results[1] as List<WaitingListRequestModel>;
        final snapshot = CoursePeopleCacheHelper.buildFromPayload(
          courseId: courseId,
          payload: payload,
          pendingRequests: pending.map((e) => e.toEntity()).toList(),
        );
        final saved = await localDataSource.saveSnapshot(
          snapshot,
          markHydrated: true,
        );
        _hydratedScopes.add(_scopeKey(capturedUserId, courseId));
        await courseRepository.syncCourseStudentCount(
          courseId,
          saved.numberOfStudents,
        );
        _emitUpdate(saved);
        return Right(saved);
      });
    } finally {
      _inFlightLoads.remove(courseId);
    }
  }

  @override
  Future<Either<Failure, CoursePeopleSnapshot>> respondToEnrollment(
    RespondToEnrollmentInput input,
  ) {
    final courseId = input.courseId.trim();
    final targetId = input.userId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.respondToEnrollment(
        courseId: courseId,
        userId: targetId,
        response: input.response,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current =
          localDataSource.getCachedPeople(courseId) ??
          CoursePeopleSnapshot(courseId: courseId, numberOfStudents: 0);
      final matchedPending =
          input.pendingRequest ??
          current.pendingRequests
              .where((r) => r.userId == targetId)
              .firstOrNull;
      final remainingPending = current.pendingRequests
          .where((r) => r.userId != targetId)
          .toList(growable: false);

      if (input.response == EnrollmentResponseChoice.reject) {
        final saved = await localDataSource.saveSnapshot(
          current.copyWith(pendingRequests: remainingPending),
        );
        _emitUpdate(saved);
        return Right(saved);
      }

      final optimisticCount = current.numberOfStudents + 1;
      await courseRepository.syncCourseStudentCount(courseId, optimisticCount);

      if (input.idGenType == StudentIdGenerationType.manual &&
          matchedPending != null) {
        final saved = await localDataSource.saveSnapshot(
          CoursePeopleCacheHelper.applySingleAcceptOptimistic(
            current: current,
            targetUserId: targetId,
            matchedPending: matchedPending,
            remainingPending: remainingPending,
            nextCount: optimisticCount,
          ),
        );
        _emitUpdate(saved);
        return Right(saved);
      }

      return _refreshEnrollmentsAfterAccept(
        courseId: courseId,
        capturedUserId: capturedUserId,
        remainingPending: remainingPending,
        fallbackSnapshot: CoursePeopleCacheHelper.applySingleAcceptOptimistic(
          current: current,
          targetUserId: targetId,
          matchedPending: matchedPending,
          remainingPending: remainingPending,
          nextCount: optimisticCount,
        ),
      );
    });
  }

  @override
  Future<
    Either<
      Failure,
      ({CoursePeopleSnapshot snapshot, BulkEnrollmentRespondResult result})
    >
  >
  respondToEnrollmentsBulk(RespondToEnrollmentsBulkInput input) {
    final courseId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      final result = await remoteDataSource.respondToEnrollmentsBulk(
        courseId: courseId,
        userIds: input.userIds.map((e) => e.trim()).toList(growable: false),
        response: input.response,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current =
          localDataSource.getCachedPeople(courseId) ??
          CoursePeopleSnapshot(courseId: courseId, numberOfStudents: 0);
      final processedIds = input.userIds.map((e) => e.trim()).toSet();
      final remainingPending = current.pendingRequests
          .where((r) => !processedIds.contains(r.userId))
          .toList(growable: false);

      if (input.response == EnrollmentResponseChoice.reject ||
          result.acceptedCount == 0) {
        final saved = await localDataSource.saveSnapshot(
          current.copyWith(pendingRequests: remainingPending),
        );
        _emitUpdate(saved);
        return Right((snapshot: saved, result: result));
      }

      final optimisticCount = current.numberOfStudents + result.acceptedCount;
      await courseRepository.syncCourseStudentCount(courseId, optimisticCount);

      final refreshed = await _refreshEnrollmentsAfterAccept(
        courseId: courseId,
        capturedUserId: capturedUserId,
        remainingPending: remainingPending,
        fallbackSnapshot: current.copyWith(
          numberOfStudents: optimisticCount,
          pendingRequests: remainingPending,
        ),
      );
      return refreshed.map((snap) => (snapshot: snap, result: result));
    });
  }

  Future<Either<Failure, CoursePeopleSnapshot>> _refreshEnrollmentsAfterAccept({
    required String courseId,
    required String capturedUserId,
    required List<WaitingListRequest> remainingPending,
    required CoursePeopleSnapshot fallbackSnapshot,
  }) async {
    try {
      final payload = await remoteDataSource.getCourseEnrollments(courseId);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final refreshed = CoursePeopleCacheHelper.buildFromPayload(
        courseId: courseId,
        payload: payload,
        pendingRequests: remainingPending,
      );
      final saved = await localDataSource.saveSnapshot(refreshed);
      await courseRepository.syncCourseStudentCount(
        courseId,
        saved.numberOfStudents,
      );
      _emitUpdate(saved);
      return Right(saved);
    } on CourseAccessRevokedException {
      rethrow;
    } catch (_) {
      final saved = await localDataSource.saveSnapshot(fallbackSnapshot);
      _emitUpdate(saved);
      return Right(saved);
    }
  }

  @override
  Future<Either<Failure, CoursePeopleSnapshot>> manageEnrollment(
    ManageEnrollmentInput input,
  ) {
    final courseId = input.courseId.trim();
    final targetUserId = input.userId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.manageEnrollment(
        courseId: courseId,
        userId: targetUserId,
        action: input.action,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current =
          localDataSource.getCachedPeople(courseId) ??
          CoursePeopleSnapshot(courseId: courseId, numberOfStudents: 0);

      if (input.action == CoursePeopleAction.remove) {
        final patch = CoursePeopleCacheHelper.applyRemoveMember(
          current: current,
          targetUserId: targetUserId,
        );
        final saved = await localDataSource.saveSnapshot(patch.snapshot);
        if (patch.wasStudent) {
          await courseRepository.syncCourseStudentCount(
            courseId,
            patch.nextCount,
          );
        }
        _emitUpdate(saved);
        return Right(saved);
      }

      final patch = CoursePeopleCacheHelper.applyPromoteToInstructor(
        current: current,
        targetUserId: targetUserId,
      );
      final saved = await localDataSource.saveSnapshot(patch.snapshot);
      await courseRepository.syncCourseStudentCount(courseId, patch.nextCount);
      _emitUpdate(saved);
      return Right(saved);
    });
  }

  @override
  Future<Either<Failure, CoursePeopleSnapshot>> resetStudentDevice({
    required String courseId,
    required String studentUserId,
  }) {
    final trimmedCourseId = courseId.trim();
    final trimmedStudentId = studentUserId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(trimmedCourseId, () async {
      await remoteDataSource.resetStudentDevice(
        courseId: trimmedCourseId,
        studentUserId: trimmedStudentId,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current =
          localDataSource.getCachedPeople(trimmedCourseId) ??
          CoursePeopleSnapshot(courseId: trimmedCourseId, numberOfStudents: 0);
      final patched = CoursePeopleCacheHelper.applyResetStudentDevice(
        current: current,
        targetUserId: trimmedStudentId,
      );
      final saved = await localDataSource.saveSnapshot(patched);
      _emitUpdate(saved);
      return Right(saved);
    });
  }

  Future<Either<Failure, T>> _runGuarded<T>(
    String courseId,
    Future<Either<Failure, T>> Function() action,
  ) async {
    try {
      return await action();
    } on CourseAccessRevokedException catch (e) {
      _hydratedScopes.removeWhere((s) => s.endsWith('::people::$courseId'));
      _inFlightLoads.remove(courseId);
      await securityPurger.purgeCourse(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Failure _mapServerException(ServerException e) {
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 401) return AuthFailure(e.message);
    if (e.statusCode == 404) return NotFoundFailure(e.message);
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }

  void _emitUpdate(CoursePeopleSnapshot snapshot) {
    if (!_updatesController.isClosed) {
      _updatesController.add(snapshot);
    }
  }

  Future<void> dispose() async {
    await _peoplePurgedSub?.cancel();
    await _coursePurgedSub?.cancel();
    await _updatesController.close();
    await _courseRemovedController.close();
  }
}
