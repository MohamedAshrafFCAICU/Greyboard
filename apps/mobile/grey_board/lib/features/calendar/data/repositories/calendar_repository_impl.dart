import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/entities/calendar_inputs.dart';
import '../../domain/repositories/i_calendar_repository.dart';
import '../datasources/calendar_local_data_source.dart';
import '../datasources/calendar_remote_data_source.dart';

/// Tier-2 encrypted SWR repository for Global Aggregated & Personal Calendar,
/// wired to `CourseCacheSecurityPurger` to evict dropped course events live.
class CalendarRepositoryImpl implements ICalendarRepository {
  final ICalendarLocalDataSource localDataSource;
  final ICalendarRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedUsers = <String>{};
  Future<Either<Failure, List<CalendarEvent>>>? _inFlightLoad;
  final StreamController<List<CalendarEvent>> _updatesController =
      StreamController<List<CalendarEvent>>.broadcast();

  StreamSubscription<String>? _coursePurgedSub;
  StreamSubscription<String>? _calendarPurgedSub;
  StreamSubscription<String>? _calendarInvalidatedSub;

  CalendarRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.securityPurger,
  }) {
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCourseEventsPurged,
    );
    _calendarPurgedSub = securityPurger.calendarPurgedEvents.listen(
      _onCourseEventsPurged,
    );
    _calendarInvalidatedSub = securityPurger.calendarInvalidatedEvents.listen(
      (_) => _hydratedUsers.clear(),
    );
  }

  Future<void> _onCourseEventsPurged(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    final pruned = await localDataSource.pruneCourseEvents(trimmed);
    if (pruned != null) {
      _emitUpdate(pruned);
    }
  }

  @override
  Stream<List<CalendarEvent>> get calendarUpdates => _updatesController.stream;

  @override
  CalendarCacheSnapshot? getCachedCalendarSync() =>
      localDataSource.getCachedCalendarSync();

  @override
  void resetHydration() {
    _hydratedUsers.clear();
    _inFlightLoad = null;
  }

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
  Future<Either<Failure, List<CalendarEvent>>> getAggregatedEvents({
    bool forceRefresh = false,
  }) {
    final capturedUserId = storageService.activeUserId;

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedUsers.contains(capturedUserId)) {
      final cached = localDataSource.getCachedEvents();
      return Future.value(Right(List<CalendarEvent>.unmodifiable(cached)));
    }

    if (!forceRefresh && _inFlightLoad != null) {
      return _inFlightLoad!;
    }

    final future = _fetchAndCacheEvents(capturedUserId: capturedUserId);
    if (!forceRefresh) {
      _inFlightLoad = future;
    }
    return future;
  }

  Future<Either<Failure, List<CalendarEvent>>> _fetchAndCacheEvents({
    required String capturedUserId,
  }) async {
    try {
      final remoteModels = await remoteDataSource.getAggregatedEvents(
        isArabic: _isArabic,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final saved = await localDataSource.saveEventsSnapshot(
        remoteModels,
        markHydrated: true,
      );
      _hydratedUsers.add(capturedUserId);
      _emitUpdate(saved);
      return Right(saved);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    } finally {
      _inFlightLoad = null;
    }
  }

  @override
  Future<Either<Failure, List<CalendarEvent>>> createPersonalEvent(
    CreatePersonalEventInput input,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final created = await remoteDataSource.createPersonalEvent(
        input,
        isArabic: _isArabic,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final saved = await localDataSource.patchCreatedEvents(created);
      _hydratedUsers.add(capturedUserId);
      _emitUpdate(saved);
      return Right(List<CalendarEvent>.unmodifiable(created));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CalendarEvent>> updatePersonalEvent(
    UpdatePersonalEventInput input,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final updated = await remoteDataSource.updatePersonalEvent(
        input,
        isArabic: _isArabic,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final saved = await localDataSource.patchUpdatedEvent(
        updated,
        updateAllInGroup: input.updateAllInGroup,
      );
      _emitUpdate(saved);
      return Right(updated);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deletePersonalEvent(
    DeletePersonalEventInput input,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      await remoteDataSource.deletePersonalEvent(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final saved = await localDataSource.patchDeletedEvent(
        eventId: input.eventId,
        deleteAll: input.deleteAll,
        recurrenceGroupId: input.recurrenceGroupId,
      );
      _emitUpdate(saved);
      return const Right(null);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  void _emitUpdate(List<CalendarEvent> events) {
    if (!_updatesController.isClosed) {
      _updatesController.add(events);
    }
  }

  Failure _mapServerException(ServerException e) {
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 401) return AuthFailure(e.message);
    if (e.statusCode == null && e.errorCode == null) {
      return NetworkFailure(e.message);
    }
    if (e.statusCode == 404 && e.errorCode == null) {
      return NotFoundFailure(e.message);
    }
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }

  Future<void> dispose() async {
    await _coursePurgedSub?.cancel();
    await _calendarPurgedSub?.cancel();
    await _calendarInvalidatedSub?.cancel();
    await _updatesController.close();
  }
}
