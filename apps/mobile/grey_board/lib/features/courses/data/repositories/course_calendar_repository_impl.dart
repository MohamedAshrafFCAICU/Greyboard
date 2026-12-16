import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_calendar_event.dart';
import '../../domain/entities/course_calendar_inputs.dart';
import '../../domain/repositories/i_course_calendar_repository.dart';
import '../datasources/course_calendar_local_data_source.dart';
import '../datasources/course_calendar_remote_data_source.dart';

/// Tier-2 SWR + Tier-3 Security-Locked repository for Course Calendar.
class CourseCalendarRepositoryImpl implements ICourseCalendarRepository {
  final ICourseCalendarLocalDataSource localDataSource;
  final ICourseCalendarRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, List<CourseCalendarEvent>>>>
  _inFlightLoads =
      <String, Future<Either<Failure, List<CourseCalendarEvent>>>>{};
  final StreamController<({String courseId, List<CourseCalendarEvent> events})>
  _updatesController =
      StreamController<
        ({String courseId, List<CourseCalendarEvent> events})
      >.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _calendarPurgedSub;
  StreamSubscription<String>? _calendarInvalidatedSub;
  StreamSubscription<String>? _coursePurgedSub;

  CourseCalendarRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.securityPurger,
  }) {
    _calendarPurgedSub = securityPurger.calendarPurgedEvents.listen(
      _onCalendarPurged,
    );
    _calendarInvalidatedSub = securityPurger.calendarInvalidatedEvents.listen(
      _onCalendarInvalidated,
    );
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCoursePurged,
    );
  }

  void _onCalendarInvalidated(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
  }

  void _onCalendarPurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
    _emitUpdate(trimmed, const <CourseCalendarEvent>[]);
  }

  void _onCoursePurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
    if (!_courseRemovedController.isClosed) {
      _courseRemovedController.add(trimmed);
    }
  }

  void _clearScopesForCourse(String courseId) {
    _hydratedScopes.removeWhere(
      (s) => s.contains('::calendar::') && s.endsWith('::$courseId'),
    );
    _inFlightLoads.remove(courseId);
  }

  @override
  Stream<({String courseId, List<CourseCalendarEvent> events})>
  get calendarUpdates => _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  CourseCalendarCacheSnapshot? getCachedCalendarSync(String courseId) =>
      localDataSource.getCachedCalendarSync(courseId);

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightLoads.clear();
  }

  String _scopeKey(String userId, String courseId) =>
      '$userId::calendar::${courseId.trim()}';

  bool _sessionChanged(String capturedUserId) =>
      capturedUserId.isEmpty || storageService.activeUserId != capturedUserId;

  bool get _isArabic {
    try {
      return storageService.getLanguage().toLowerCase() == 'ar';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Either<Failure, List<CourseCalendarEvent>>> getCourseEvents(
    String courseId, {
    bool forceRefresh = false,
  }) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, trimmedId);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedEvents(trimmedId);
      return Future.value(
        Right(List<CourseCalendarEvent>.unmodifiable(cached)),
      );
    }

    if (!forceRefresh && _inFlightLoads.containsKey(trimmedId)) {
      return _inFlightLoads[trimmedId]!;
    }

    final future = _fetchAndCacheEvents(
      courseId: trimmedId,
      capturedUserId: capturedUserId,
    );
    if (!forceRefresh) {
      _inFlightLoads[trimmedId] = future;
    }
    return future;
  }

  Future<Either<Failure, List<CourseCalendarEvent>>> _fetchAndCacheEvents({
    required String courseId,
    required String capturedUserId,
  }) async {
    try {
      final remoteModels = await remoteDataSource.getCourseEvents(
        courseId,
        isArabic: _isArabic,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final saved = await localDataSource.saveEventsSnapshot(
        courseId,
        remoteModels,
        markHydrated: true,
      );
      _hydratedScopes.add(_scopeKey(capturedUserId, courseId));
      _emitUpdate(courseId, saved);
      return Right(saved);
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    } finally {
      _inFlightLoads.remove(courseId);
    }
  }

  @override
  Future<Either<Failure, List<CourseCalendarEvent>>> createEvent(
    CreateCourseCalendarEventInput input,
  ) async {
    final trimmedId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final created = await remoteDataSource.createEvent(
        input,
        isArabic: _isArabic,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final saved = await localDataSource.patchCreatedEvents(
        trimmedId,
        created,
      );
      _hydratedScopes.add(_scopeKey(capturedUserId, trimmedId));
      _emitUpdate(trimmedId, saved);
      return Right(List<CourseCalendarEvent>.unmodifiable(created));
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(trimmedId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CourseCalendarEvent>> updateEvent(
    UpdateCourseCalendarEventInput input,
  ) async {
    final trimmedId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final updated = await remoteDataSource.updateEvent(
        input,
        isArabic: _isArabic,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final saved = await localDataSource.patchUpdatedEvent(
        trimmedId,
        updated,
        updateAllInGroup: input.updateAllInGroup,
      );
      _emitUpdate(trimmedId, saved);
      return Right(updated);
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(trimmedId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteEvent(
    DeleteCourseCalendarEventInput input,
  ) async {
    final trimmedId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      await remoteDataSource.deleteEvent(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final saved = await localDataSource.patchDeletedEvent(
        trimmedId,
        eventId: input.eventId,
        deleteAll: input.deleteAll,
        recurrenceGroupId: input.recurrenceGroupId,
      );
      _emitUpdate(trimmedId, saved);
      return const Right(unit);
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(trimmedId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  void _emitUpdate(String courseId, List<CourseCalendarEvent> events) {
    if (!_updatesController.isClosed) {
      _updatesController.add((courseId: courseId, events: events));
    }
  }

  Future<void> _handleCourseRevoked(String courseId) async {
    _clearScopesForCourse(courseId);
    await securityPurger.purgeCourse(courseId);
  }

  Failure _mapServerException(ServerException e) {
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 401) return AuthFailure(e.message);
    if (e.statusCode == 404 && e.errorCode == null) {
      return NotFoundFailure(e.message);
    }
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }

  Future<void> dispose() async {
    await _calendarPurgedSub?.cancel();
    await _calendarInvalidatedSub?.cancel();
    await _coursePurgedSub?.cancel();
    await _updatesController.close();
    await _courseRemovedController.close();
  }
}
