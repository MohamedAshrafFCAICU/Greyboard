import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/models/paginated_result.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../domain/entities/course_cache_snapshot.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_summary.dart';
import '../../domain/entities/create_course_input.dart';
import '../../domain/entities/create_course_result.dart';
import '../../domain/entities/delete_course_options.dart';
import '../../domain/entities/join_course_result.dart';
import '../../domain/entities/update_course_input.dart';
import '../../domain/repositories/i_course_repository.dart';
import '../datasources/course_local_data_source.dart';
import '../datasources/course_remote_data_source.dart';

/// Tier-2 SWR + Tier-3 Security-Locked repository for Courses.
///
/// Implements:
/// - Independent 0ms synchronous cache reads for Active (`courses_box`) and
///   Archived (`archived_courses_box`) courses.
/// - Rule 10 session-scoped hydration (`<userId>::enrolled`, `<userId>::archived`)
///   with synchronous `_inFlight` deduplication and cross-user abort guards.
/// - Search-safe Tier-3 purge guard: filtered `?search=` queries NEVER
///   overwrite Hive or trigger `purgeRemovedCourses`.
/// - Online-only paginated Public Catalog (`GET /api/course/public`).
class CourseRepositoryImpl implements ICourseRepository {
  static const String _enrolledScope = 'enrolled';
  static const String _archivedScope = 'archived';

  final ICourseLocalDataSource localDataSource;
  final ICourseRemoteDataSource remoteDataSource;
  final StorageService storageService;

  final Set<String> _hydratedScopes = <String>{};
  final StreamController<List<CourseSummary>> _enrolledUpdatesController =
      StreamController<List<CourseSummary>>.broadcast();
  final StreamController<List<CourseSummary>> _archivedUpdatesController =
      StreamController<List<CourseSummary>>.broadcast();
  final StreamController<CourseDetail> _courseDetailUpdatesController =
      StreamController<CourseDetail>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  Future<Either<Failure, List<CourseSummary>>>? _inFlightEnrolled;
  Future<Either<Failure, List<CourseSummary>>>? _inFlightForceRefreshEnrolled;
  Future<Either<Failure, List<CourseSummary>>>? _inFlightArchived;
  Future<Either<Failure, List<CourseSummary>>>? _inFlightForceRefreshArchived;
  final Map<String, Future<Either<Failure, CourseDetail>>>
  _inFlightCourseDetails = <String, Future<Either<Failure, CourseDetail>>>{};
  final Map<String, Future<Either<Failure, CourseDetail>>>
  _inFlightForceRefreshCourseDetails =
      <String, Future<Either<Failure, CourseDetail>>>{};

  CourseRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
  });

  @override
  Stream<List<CourseSummary>> get enrolledCoursesUpdates =>
      _enrolledUpdatesController.stream;

  @override
  Stream<List<CourseSummary>> get archivedCoursesUpdates =>
      _archivedUpdatesController.stream;

  @override
  Stream<CourseDetail> get courseDetailUpdates =>
      _courseDetailUpdatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  CourseCacheSnapshot? getCachedEnrolledSync() =>
      localDataSource.getCachedEnrolledSync();

  @override
  CourseCacheSnapshot? getCachedArchivedSync() =>
      localDataSource.getCachedArchivedSync();

  @override
  CourseDetail? getCachedCourseDetailSync(
    String courseId, {
    bool? isArchivedHint,
  }) => localDataSource.getCachedCourseDetailSync(
    courseId,
    isArchivedHint: isArchivedHint,
  );

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightEnrolled = null;
    _inFlightForceRefreshEnrolled = null;
    _inFlightArchived = null;
    _inFlightForceRefreshArchived = null;
    _inFlightCourseDetails.clear();
    _inFlightForceRefreshCourseDetails.clear();
  }

  String _scopeKey(String userId, String scope) => '$userId::$scope';

  bool get _isArabic {
    try {
      return storageService.getLanguage().toLowerCase() == 'ar';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Either<Failure, List<CourseSummary>>> getEnrolledCourses({
    String? search,
    bool forceRefresh = false,
  }) {
    final cleanSearch = search?.trim() ?? '';
    if (cleanSearch.isNotEmpty) {
      return _fetchFilteredEnrolled(cleanSearch);
    }

    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, _enrolledScope);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedEnrolled();
      return Future.value(
        Right(
          List<CourseSummary>.unmodifiable(cached.map((m) => m.toEntity())),
        ),
      );
    }

    if (_inFlightForceRefreshEnrolled != null) {
      return _inFlightForceRefreshEnrolled!;
    }

    if (!forceRefresh && _inFlightEnrolled != null) {
      return _inFlightEnrolled!;
    }

    // Synchronous assignment before any await prevents duplicate concurrent HTTP calls.
    final future = _fetchAndCacheEnrolled(
      capturedUserId: capturedUserId,
      isForceRefresh: forceRefresh,
    );
    if (forceRefresh) {
      _inFlightForceRefreshEnrolled = future;
    } else {
      _inFlightEnrolled = future;
    }
    return future;
  }

  Future<Either<Failure, List<CourseSummary>>> _fetchFilteredEnrolled(
    String search,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final models = await remoteDataSource.getEnrolledCourses(
        search: search,
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      // Search-safe guard: NEVER overwrite Hive or purge on filtered queries.
      return Right(
        List<CourseSummary>.unmodifiable(models.map((m) => m.toEntity())),
      );
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<Either<Failure, List<CourseSummary>>> _fetchAndCacheEnrolled({
    required String capturedUserId,
    required bool isForceRefresh,
  }) async {
    try {
      final models = await remoteDataSource.getEnrolledCourses(
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      await localDataSource.replaceEnrolledCourses(models);
      _hydratedScopes.add(_scopeKey(capturedUserId, _enrolledScope));

      final entities = List<CourseSummary>.unmodifiable(
        localDataSource.getCachedEnrolled().map((m) => m.toEntity()),
      );
      if (!_enrolledUpdatesController.isClosed) {
        _enrolledUpdatesController.add(entities);
      }
      return Right(entities);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    } finally {
      if (isForceRefresh) {
        _inFlightForceRefreshEnrolled = null;
      } else {
        _inFlightEnrolled = null;
      }
    }
  }

  @override
  Future<Either<Failure, List<CourseSummary>>> getArchivedCourses({
    String? search,
    bool forceRefresh = false,
  }) {
    final cleanSearch = search?.trim() ?? '';
    if (cleanSearch.isNotEmpty) {
      return _fetchFilteredArchived(cleanSearch);
    }

    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, _archivedScope);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedArchived();
      return Future.value(
        Right(
          List<CourseSummary>.unmodifiable(cached.map((m) => m.toEntity())),
        ),
      );
    }

    if (_inFlightForceRefreshArchived != null) {
      return _inFlightForceRefreshArchived!;
    }

    if (!forceRefresh && _inFlightArchived != null) {
      return _inFlightArchived!;
    }

    final future = _fetchAndCacheArchived(
      capturedUserId: capturedUserId,
      isForceRefresh: forceRefresh,
    );
    if (forceRefresh) {
      _inFlightForceRefreshArchived = future;
    } else {
      _inFlightArchived = future;
    }
    return future;
  }

  Future<Either<Failure, List<CourseSummary>>> _fetchFilteredArchived(
    String search,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final models = await remoteDataSource.getArchivedCourses(
        search: search,
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      // Search-safe guard: NEVER overwrite Hive or purge on filtered queries.
      return Right(
        List<CourseSummary>.unmodifiable(models.map((m) => m.toEntity())),
      );
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<Either<Failure, List<CourseSummary>>> _fetchAndCacheArchived({
    required String capturedUserId,
    required bool isForceRefresh,
  }) async {
    try {
      final models = await remoteDataSource.getArchivedCourses(
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      await localDataSource.replaceArchivedCourses(models);
      _hydratedScopes.add(_scopeKey(capturedUserId, _archivedScope));

      final entities = List<CourseSummary>.unmodifiable(
        localDataSource.getCachedArchived().map((m) => m.toEntity()),
      );
      if (!_archivedUpdatesController.isClosed) {
        _archivedUpdatesController.add(entities);
      }
      return Right(entities);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    } finally {
      if (isForceRefresh) {
        _inFlightForceRefreshArchived = null;
      } else {
        _inFlightArchived = null;
      }
    }
  }

  @override
  Future<Either<Failure, PaginatedResult<CourseSummary>>> getPublicCourses({
    String? search,
    int pageIndex = 1,
    int pageSize = AppConstants.defaultPageSize,
  }) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final result = await remoteDataSource.getPublicCourses(
        search: search,
        pageIndex: pageIndex,
        pageSize: pageSize,
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final entities = List<CourseSummary>.unmodifiable(
        result.items.map((m) => m.toEntity()),
      );
      return Right(
        PaginatedResult<CourseSummary>(
          items: entities,
          pageIndex: result.pageIndex,
          pageSize: result.pageSize,
          totalCount: result.totalCount,
          totalPages: result.totalPages,
          hasPreviousPage: result.hasPreviousPage,
          hasNextPage: result.hasNextPage,
        ),
      );
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CreateCourseResult>> createCourse(
    CreateCourseInput input,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final result = await remoteDataSource.createCourse(input);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      // Best-effort refresh so active dashboard reflects the new course cleanly.
      unawaited(getEnrolledCourses(forceRefresh: true));
      return Right(result.toEntity());
    } on MediaValidationFailure catch (e) {
      return Left(_mapMediaFailure(e));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, JoinCourseResult>> joinCourse(
    JoinCourseInput input,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.joinCourse(input);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final entity = model.toEntity();
      if (!entity.isWaitlisted) {
        unawaited(getEnrolledCourses(forceRefresh: true));
      }
      return Right(entity);
    } on StudentIdRequiredException catch (e) {
      return Left(StudentIdRequiredFailure(e.message));
    } on EntryCodeRequiredException catch (e) {
      return Left(EntryCodeRequiredFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CourseDetail>> getCourseDetail(
    String courseId, {
    bool forceRefresh = false,
    bool? isArchivedHint,
  }) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, 'course_detail::$trimmedId');

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedCourseDetailSync(
        trimmedId,
        isArchivedHint: isArchivedHint,
      );
      if (cached != null) {
        return Future.value(Right(cached));
      }
    }

    if (_inFlightForceRefreshCourseDetails.containsKey(trimmedId)) {
      return _inFlightForceRefreshCourseDetails[trimmedId]!;
    }

    if (!forceRefresh && _inFlightCourseDetails.containsKey(trimmedId)) {
      return _inFlightCourseDetails[trimmedId]!;
    }

    final future = _fetchAndCacheCourseDetail(
      courseId: trimmedId,
      capturedUserId: capturedUserId,
      isArchivedHint: isArchivedHint,
      isForceRefresh: forceRefresh,
    );
    if (forceRefresh) {
      _inFlightForceRefreshCourseDetails[trimmedId] = future;
    } else {
      _inFlightCourseDetails[trimmedId] = future;
    }
    return future;
  }

  Future<Either<Failure, CourseDetail>> _fetchAndCacheCourseDetail({
    required String courseId,
    required String capturedUserId,
    bool? isArchivedHint,
    required bool isForceRefresh,
  }) async {
    try {
      final rawModel = await remoteDataSource.getCourseById(
        courseId,
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final resolvedArchived =
          isArchivedHint ??
          (rawModel.isArchived ||
              localDataSource.isCourseArchivedSync(courseId));
      final knownIdGen =
          rawModel.idGenType ?? localDataSource.getKnownIdGenTypeSync(courseId);
      final model = rawModel.copyWith(
        isArchived: resolvedArchived,
        idGenType: knownIdGen,
      );

      await localDataSource.saveCourseDetail(model);
      await localDataSource.patchCourseSummaryFromDetail(model);
      _hydratedScopes.add(
        _scopeKey(capturedUserId, 'course_detail::$courseId'),
      );

      final entity = model.toEntity();
      if (!_courseDetailUpdatesController.isClosed) {
        _courseDetailUpdatesController.add(entity);
      }
      _broadcastSummaryLists();
      return Right(entity);
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    } finally {
      if (isForceRefresh) {
        _inFlightForceRefreshCourseDetails.remove(courseId);
      } else {
        _inFlightCourseDetails.remove(courseId);
      }
    }
  }

  @override
  Future<Either<Failure, CourseDetail>> updateCourse(
    UpdateCourseInput input,
  ) async {
    final capturedUserId = storageService.activeUserId;
    final courseId = input.courseId.trim();
    try {
      final rawModel = await remoteDataSource.updateCourse(
        input,
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final resolvedArchived = localDataSource.isCourseArchivedSync(courseId);
      final model = rawModel.copyWith(
        isArchived: resolvedArchived,
        idGenType: input.idGenType,
      );
      await localDataSource.saveCourseDetail(model);
      await localDataSource.patchCourseSummaryFromDetail(model);
      _hydratedScopes.add(
        _scopeKey(capturedUserId, 'course_detail::$courseId'),
      );

      final entity = model.toEntity();
      if (!_courseDetailUpdatesController.isClosed) {
        _courseDetailUpdatesController.add(entity);
      }
      _broadcastSummaryLists();
      return Right(entity);
    } on MediaValidationFailure catch (e) {
      return Left(_mapMediaFailure(e));
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CourseDetail>> archiveCourse(String courseId) =>
      _transitionArchiveState(courseId, targetArchived: true);

  @override
  Future<Either<Failure, CourseDetail>> unarchiveCourse(String courseId) =>
      _transitionArchiveState(courseId, targetArchived: false);

  Future<Either<Failure, CourseDetail>> _transitionArchiveState(
    String courseId, {
    required bool targetArchived,
  }) async {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final rawModel = targetArchived
          ? await remoteDataSource.archiveCourse(trimmedId, isArabic: _isArabic)
          : await remoteDataSource.unarchiveCourse(
              trimmedId,
              isArabic: _isArabic,
            );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final knownIdGen =
          rawModel.idGenType ??
          localDataSource.getKnownIdGenTypeSync(trimmedId);
      final model = rawModel.copyWith(
        isArchived: targetArchived,
        idGenType: knownIdGen,
      );
      await localDataSource.moveCourseArchiveState(
        model,
        isArchived: targetArchived,
      );
      _hydratedScopes.add(
        _scopeKey(capturedUserId, 'course_detail::$trimmedId'),
      );

      final entity = model.toEntity();
      if (!_courseDetailUpdatesController.isClosed) {
        _courseDetailUpdatesController.add(entity);
      }
      _broadcastSummaryLists();
      return Right(entity);
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(trimmedId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      if ((targetArchived &&
              e.errorCode ==
                  CourseRemoteDataSourceImpl.courseAlreadyArchivedErrorCode) ||
          (!targetArchived &&
              e.errorCode ==
                  CourseRemoteDataSourceImpl.courseAlreadyActiveErrorCode)) {
        final healed = await localDataSource.syncLocalArchiveState(
          trimmedId,
          isArchived: targetArchived,
        );
        if (healed != null && !_courseDetailUpdatesController.isClosed) {
          _courseDetailUpdatesController.add(healed);
        }
        _broadcastSummaryLists();
      }
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> leaveCourse(String courseId) async {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      await remoteDataSource.leaveCourse(trimmedId);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      await _handleCourseRevoked(trimmedId);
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

  @override
  Future<Either<Failure, DeleteCourseResult>> deleteCourse(
    String courseId,
    DeleteCourseOptions options,
  ) async {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final result = await remoteDataSource.deleteCourse(trimmedId, options);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      if (result.courseDeleted) {
        await _handleCourseRevoked(trimmedId);
      } else {
        if (options.deleteAnnouncements) {
          await localDataSource.purgeCourseAnnouncements(trimmedId);
        }
        if (options.deleteContent) {
          await localDataSource.purgeCourseContent(trimmedId);
        }
        if (options.deletePeople) {
          await localDataSource.purgeCoursePeople(trimmedId);
          await syncCourseStudentCount(trimmedId, 0);
        }
        if (options.deleteAttendance) {
          await localDataSource.purgeCourseAttendance(trimmedId);
        }
        if (options.deleteCalendar) {
          await localDataSource.purgeCourseCalendar(trimmedId);
        }
        if (options.deleteClasswork) {
          await localDataSource.purgeCourseClasswork(trimmedId);
          if (!options.deleteCalendar) {
            localDataSource.notifyCourseCalendarInvalidated(trimmedId);
          }
        }
        if (options.deleteGrades) {
          await localDataSource.purgeCourseGrades(trimmedId);
        } else if (options.deleteClasswork ||
            options.deleteAttendance ||
            options.deletePeople) {
          localDataSource.notifyCourseGradesInvalidated(trimmedId);
        }
        unawaited(getCourseDetail(trimmedId, forceRefresh: true));
      }
      return Right(result);
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(trimmedId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<void> _handleCourseRevoked(String courseId) async {
    _hydratedScopes.removeWhere(
      (s) => s.endsWith('::course_detail::$courseId'),
    );
    await purgeCourseCache(courseId);
    if (!_courseRemovedController.isClosed) {
      _courseRemovedController.add(courseId);
    }
  }

  void _broadcastSummaryLists() {
    if (!_enrolledUpdatesController.isClosed) {
      final remainingEnrolled = List<CourseSummary>.unmodifiable(
        localDataSource.getCachedEnrolled().map((m) => m.toEntity()),
      );
      _enrolledUpdatesController.add(remainingEnrolled);
    }
    if (!_archivedUpdatesController.isClosed) {
      final remainingArchived = List<CourseSummary>.unmodifiable(
        localDataSource.getCachedArchived().map((m) => m.toEntity()),
      );
      _archivedUpdatesController.add(remainingArchived);
    }
  }

  @override
  Future<void> purgeCourseCache(String courseId) async {
    await localDataSource.purgeCourse(courseId);
    _broadcastSummaryLists();
  }

  @override
  Future<void> syncCourseStudentCount(String courseId, int studentCount) async {
    final patched = await localDataSource.patchCourseStudentCount(
      courseId,
      studentCount,
    );
    if (patched != null && !_courseDetailUpdatesController.isClosed) {
      _courseDetailUpdatesController.add(patched);
    }
    _broadcastSummaryLists();
  }

  MediaInputFailure _mapMediaFailure(MediaValidationFailure failure) {
    final mapped = switch (failure.code) {
      MediaValidationErrorCode.unreadable => MediaInputErrorCode.unreadable,
      MediaValidationErrorCode.emptyFile => MediaInputErrorCode.emptyFile,
      MediaValidationErrorCode.disallowedExtension =>
        MediaInputErrorCode.disallowedExtension,
      MediaValidationErrorCode.suspiciousFileName =>
        MediaInputErrorCode.suspiciousFileName,
      MediaValidationErrorCode.fileTooLarge => MediaInputErrorCode.fileTooLarge,
      MediaValidationErrorCode.invalidSignature =>
        MediaInputErrorCode.invalidSignature,
    };
    return MediaInputFailure(mapped, failure.message);
  }

  Failure _mapServerException(ServerException e) {
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 401) {
      return AuthFailure(e.message);
    }
    if (e.statusCode == 404) {
      return NotFoundFailure(e.message);
    }
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }
}
