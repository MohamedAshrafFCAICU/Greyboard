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
import '../../domain/entities/course_summary.dart';
import '../../domain/entities/create_course_input.dart';
import '../../domain/entities/create_course_result.dart';
import '../../domain/entities/join_course_result.dart';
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

  Future<Either<Failure, List<CourseSummary>>>? _inFlightEnrolled;
  Future<Either<Failure, List<CourseSummary>>>? _inFlightArchived;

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
  CourseCacheSnapshot? getCachedEnrolledSync() =>
      localDataSource.getCachedEnrolledSync();

  @override
  CourseCacheSnapshot? getCachedArchivedSync() =>
      localDataSource.getCachedArchivedSync();

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightEnrolled = null;
    _inFlightArchived = null;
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

    if (!forceRefresh && _inFlightEnrolled != null) {
      return _inFlightEnrolled!;
    }

    // Synchronous assignment before any await prevents duplicate concurrent HTTP calls.
    final future = _fetchAndCacheEnrolled(capturedUserId: capturedUserId);
    _inFlightEnrolled = future;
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
      _inFlightEnrolled = null;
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

    if (!forceRefresh && _inFlightArchived != null) {
      return _inFlightArchived!;
    }

    final future = _fetchAndCacheArchived(capturedUserId: capturedUserId);
    _inFlightArchived = future;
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
      _inFlightArchived = null;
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
  Future<void> purgeCourseCache(String courseId) async {
    await localDataSource.purgeCourse(courseId);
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
