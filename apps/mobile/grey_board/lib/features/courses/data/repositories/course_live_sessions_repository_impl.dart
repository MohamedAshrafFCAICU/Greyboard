import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_live_session.dart';
import '../../domain/repositories/i_course_live_sessions_repository.dart';
import '../datasources/course_live_sessions_local_data_source.dart';
import '../datasources/course_live_sessions_remote_data_source.dart';
import '../models/course_live_session_model.dart';

/// Tier-2 Encrypted SWR + Tier-3 Security-Locked repository for Course Live Sessions.
///
/// Safe [CourseLiveSession] metadata is cached in `live_sessions_box`.
/// [JoinLiveSessionInfo] (JWTs) and [LiveSessionViolation] logs stay strictly
/// Tier-1 RAM-only and are never written to Hive.
class CourseLiveSessionsRepositoryImpl
    implements ICourseLiveSessionsRepository {
  final ICourseLiveSessionsLocalDataSource localDataSource;
  final ICourseLiveSessionsRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, List<CourseLiveSession>>>>
  _inFlightLoads = <String, Future<Either<Failure, List<CourseLiveSession>>>>{};

  // Strictly Tier-1 RAM-only cache; never persisted to Hive.
  final Map<String, List<LiveSessionViolation>> _violationsRamCache =
      <String, List<LiveSessionViolation>>{};

  final StreamController<CourseLiveSessionsCacheUpdate> _updatesController =
      StreamController<CourseLiveSessionsCacheUpdate>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _liveSessionsPurgedSub;
  StreamSubscription<String>? _coursePurgedSub;

  CourseLiveSessionsRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.securityPurger,
  }) {
    _liveSessionsPurgedSub = securityPurger.liveSessionsPurgedEvents.listen(
      _onLiveSessionsPurged,
    );
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCoursePurged,
    );
  }

  void _onLiveSessionsPurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
    unawaited(localDataSource.clearHydrationFlag(trimmed));
    _emitUpdate(trimmed, const <CourseLiveSession>[]);
  }

  void _onCoursePurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
    unawaited(localDataSource.clearHydrationFlag(trimmed));
    if (!_courseRemovedController.isClosed) {
      _courseRemovedController.add(trimmed);
    }
  }

  void _clearScopesForCourse(String courseId) {
    _hydratedScopes.removeWhere(
      (s) => s.contains('::live_sessions::') && s.endsWith('::$courseId'),
    );
    _violationsRamCache.removeWhere(
      (k, _) => k.contains('::live_violations::$courseId::'),
    );
    _inFlightLoads.remove(courseId);
  }

  String _scopeKey(String courseId) =>
      '${storageService.activeUserId}::live_sessions::${courseId.trim()}';

  String _violationsKey(String courseId, String sessionId) =>
      '${storageService.activeUserId}::live_violations::${courseId.trim()}::${sessionId.trim()}';

  @override
  CourseLiveSessionsCacheSnapshot? getCachedLiveSessionsSync(String courseId) =>
      localDataSource.getCachedLiveSessionsSync(courseId);

  @override
  List<LiveSessionViolation>? getCachedViolationsSync(
    String courseId,
    String sessionId,
  ) => _violationsRamCache[_violationsKey(courseId, sessionId)];

  @override
  Stream<CourseLiveSessionsCacheUpdate> get liveSessionsUpdates =>
      _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightLoads.clear();
    _violationsRamCache.clear();
  }

  @override
  Future<Either<Failure, List<CourseLiveSession>>> getLiveSessions(
    String courseId, {
    bool forceRefresh = false,
  }) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) {
      return const Left(ValidationFailure('Invalid course ID.'));
    }

    final scope = _scopeKey(trimmed);
    if (!forceRefresh && _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedLiveSessionsSync(trimmed);
      if (cached != null && cached.isHydrated) {
        return Right(cached.sessions);
      }
    }

    if (!forceRefresh) {
      final inFlight = _inFlightLoads[trimmed];
      if (inFlight != null) return inFlight;
    }

    final future = _fetchAndStore(trimmed);
    _inFlightLoads[trimmed] = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightLoads[trimmed], future)) {
        _inFlightLoads.remove(trimmed);
      }
    }
  }

  Future<Either<Failure, List<CourseLiveSession>>> _fetchAndStore(
    String courseId,
  ) async {
    final requestUserId = storageService.activeUserId;
    final scope = '$requestUserId::live_sessions::$courseId';
    try {
      final models = await remoteDataSource.getLiveSessions(courseId);
      if (storageService.activeUserId != requestUserId) {
        return const Right(<CourseLiveSession>[]);
      }
      final saved = await localDataSource.replaceLiveSessions(courseId, models);
      _hydratedScopes.add(scope);
      final entities = List<CourseLiveSession>.unmodifiable(
        saved.map((m) => m.toEntity()),
      );
      _emitUpdate(courseId, entities);
      return Right(entities);
    } on CourseAccessRevokedException catch (e) {
      await _handleAccessRevoked(courseId, requestUserId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CourseLiveSession>> createLiveSession(
    CreateLiveSessionInput input,
  ) async {
    final requestUserId = storageService.activeUserId;
    try {
      final created = await remoteDataSource.createLiveSession(input);
      if (storageService.activeUserId == requestUserId) {
        final updated = await localDataSource.upsertLiveSession(
          input.courseId,
          created,
        );
        _emitUpdate(
          input.courseId,
          List<CourseLiveSession>.unmodifiable(
            updated.map((m) => m.toEntity()),
          ),
        );
      }
      return Right(created.toEntity());
    } on CourseAccessRevokedException catch (e) {
      await _handleAccessRevoked(input.courseId, requestUserId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CourseLiveSession>> startLiveSession(
    String courseId,
    String sessionId,
  ) => _mutateSessionState(
    courseId: courseId,
    mutate: () => remoteDataSource.startLiveSession(courseId, sessionId),
  );

  @override
  Future<Either<Failure, CourseLiveSession>> endLiveSession(
    String courseId,
    String sessionId,
  ) => _mutateSessionState(
    courseId: courseId,
    mutate: () => remoteDataSource.endLiveSession(courseId, sessionId),
  );

  Future<Either<Failure, CourseLiveSession>> _mutateSessionState({
    required String courseId,
    required Future<CourseLiveSessionModel> Function() mutate,
  }) async {
    final requestUserId = storageService.activeUserId;
    try {
      final updatedModel = await mutate();
      if (storageService.activeUserId == requestUserId) {
        final updatedList = await localDataSource.upsertLiveSession(
          courseId,
          updatedModel,
        );
        _emitUpdate(
          courseId,
          List<CourseLiveSession>.unmodifiable(
            updatedList.map((m) => m.toEntity()),
          ),
        );
      }
      return Right(updatedModel.toEntity());
    } on CourseAccessRevokedException catch (e) {
      await _handleAccessRevoked(courseId, requestUserId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteLiveSession(
    String courseId,
    String sessionId,
  ) async {
    final requestUserId = storageService.activeUserId;
    try {
      await remoteDataSource.deleteLiveSession(courseId, sessionId);
      if (storageService.activeUserId == requestUserId) {
        _violationsRamCache.remove(_violationsKey(courseId, sessionId));
        final remaining = await localDataSource.removeLiveSession(
          courseId,
          sessionId,
        );
        _emitUpdate(
          courseId,
          List<CourseLiveSession>.unmodifiable(
            remaining.map((m) => m.toEntity()),
          ),
        );
      }
      return const Right(unit);
    } on CourseAccessRevokedException catch (e) {
      await _handleAccessRevoked(courseId, requestUserId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, JoinLiveSessionInfo>> joinLiveSession(
    String courseId,
    String sessionId,
  ) async {
    final requestUserId = storageService.activeUserId;
    try {
      final info = await remoteDataSource.joinLiveSession(courseId, sessionId);
      // Backend auto-starts a Scheduled session when a Moderator joins it;
      // reflect that transition immediately in local cache & workspace badge.
      if (info.isModerator && storageService.activeUserId == requestUserId) {
        final updated = await localDataSource.markSessionLive(
          courseId,
          sessionId,
        );
        _emitUpdate(
          courseId,
          List<CourseLiveSession>.unmodifiable(
            updated.map((m) => m.toEntity()),
          ),
        );
      }
      return Right(info);
    } on CourseAccessRevokedException catch (e) {
      await _handleAccessRevoked(courseId, requestUserId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> reportViolation(
    ReportLiveSessionViolationInput input,
  ) async {
    final requestUserId = storageService.activeUserId;
    try {
      await remoteDataSource.reportViolation(input);
      return const Right(unit);
    } on CourseAccessRevokedException catch (e) {
      await _handleAccessRevoked(input.courseId, requestUserId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<LiveSessionViolation>>> getViolations(
    String courseId,
    String sessionId, {
    bool forceRefresh = false,
  }) async {
    final key = _violationsKey(courseId, sessionId);
    if (!forceRefresh) {
      final cached = _violationsRamCache[key];
      if (cached != null) return Right(cached);
    }

    final requestUserId = storageService.activeUserId;
    try {
      final items = await remoteDataSource.getViolations(courseId, sessionId);
      if (storageService.activeUserId != requestUserId) {
        return const Right(<LiveSessionViolation>[]);
      }
      final frozen = List<LiveSessionViolation>.unmodifiable(items);
      _violationsRamCache['$requestUserId::live_violations::${courseId.trim()}::${sessionId.trim()}'] =
          frozen;
      return Right(frozen);
    } on CourseAccessRevokedException catch (e) {
      await _handleAccessRevoked(courseId, requestUserId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<void> _handleAccessRevoked(
    String courseId,
    String requestUserId,
  ) async {
    if (storageService.activeUserId != requestUserId) return;
    _clearScopesForCourse(courseId);
    await securityPurger.purgeCourse(courseId, userIdOverride: requestUserId);
  }

  void _emitUpdate(String courseId, List<CourseLiveSession> sessions) {
    if (!_updatesController.isClosed) {
      _updatesController.add(
        CourseLiveSessionsCacheUpdate(courseId: courseId, sessions: sessions),
      );
    }
  }

  Failure _mapServerException(ServerException e) {
    if (e.statusCode == 0) {
      return NetworkFailure(e.message);
    }
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }

  Future<void> dispose() async {
    await _liveSessionsPurgedSub?.cancel();
    await _coursePurgedSub?.cancel();
    await _updatesController.close();
    await _courseRemovedController.close();
  }
}
