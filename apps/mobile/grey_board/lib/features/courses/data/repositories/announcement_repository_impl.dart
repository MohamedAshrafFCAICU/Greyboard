import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../domain/entities/announcement_comment.dart';
import '../../domain/entities/announcement_inputs.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/repositories/i_announcement_repository.dart';
import '../datasources/announcement_local_data_source.dart';
import '../datasources/announcement_remote_data_source.dart';
import 'announcement_comments_cache_delegate.dart';

/// Tier-2 Encrypted SWR + Tier-3 Security-Locked repository for Course
/// Announcements & Threaded Comments.
class AnnouncementRepositoryImpl implements IAnnouncementRepository {
  final IAnnouncementLocalDataSource localDataSource;
  final IAnnouncementRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  late final AnnouncementCommentsCacheDelegate _commentsDelegate;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, List<CourseAnnouncement>>>>
  _inFlightLists =
      <String, Future<Either<Failure, List<CourseAnnouncement>>>>{};
  final StreamController<AnnouncementsCacheUpdate> _updatesController =
      StreamController<AnnouncementsCacheUpdate>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _announcementsPurgedSub;
  StreamSubscription<String>? _coursePurgedSub;

  AnnouncementRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.securityPurger,
  }) {
    _commentsDelegate = AnnouncementCommentsCacheDelegate(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storageService,
      onCourseRevoked: _handleCourseRevoked,
      onListUpdated: _emitListUpdate,
      mapServerException: _mapServerException,
    );
    _announcementsPurgedSub = securityPurger.announcementsPurgedEvents.listen(
      _onAnnouncementsPurged,
    );
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCoursePurged,
    );
  }

  void _onAnnouncementsPurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _hydratedScopes.removeWhere((s) => s.endsWith('::announcements::$trimmed'));
    _inFlightLists.remove(trimmed);
    _commentsDelegate.clearCourseScopes(trimmed);
    if (!_updatesController.isClosed) {
      _updatesController.add(
        AnnouncementsCacheUpdate(
          courseId: trimmed,
          items: const <CourseAnnouncement>[],
        ),
      );
    }
  }

  void _onCoursePurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _hydratedScopes.removeWhere((s) => s.endsWith('::announcements::$trimmed'));
    _inFlightLists.remove(trimmed);
    _commentsDelegate.clearCourseScopes(trimmed);
    if (!_courseRemovedController.isClosed) {
      _courseRemovedController.add(trimmed);
    }
  }

  @override
  Stream<AnnouncementsCacheUpdate> get announcementsUpdates =>
      _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  AnnouncementsCacheSnapshot? getCachedAnnouncementsSync(String courseId) =>
      localDataSource.getCachedAnnouncementsSync(courseId);

  @override
  CommentsCacheSnapshot? getCachedCommentsSync(
    String courseId,
    String announcementId,
  ) => _commentsDelegate.getCachedCommentsSync(courseId, announcementId);

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightLists.clear();
    _commentsDelegate.resetHydration();
  }

  String _scopeKey(String userId, String courseId) =>
      '$userId::announcements::${courseId.trim()}';

  bool get _isArabic {
    try {
      return storageService.getLanguage().toLowerCase() == 'ar';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Either<Failure, List<CourseAnnouncement>>> getAnnouncements(
    String courseId, {
    bool forceRefresh = false,
  }) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, trimmedId);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedAnnouncements(trimmedId);
      return Future.value(
        Right(
          List<CourseAnnouncement>.unmodifiable(
            cached.map((m) => m.toEntity()),
          ),
        ),
      );
    }

    if (_inFlightLists.containsKey(trimmedId)) {
      return _inFlightLists[trimmedId]!;
    }

    final future = _fetchAndCacheList(
      courseId: trimmedId,
      capturedUserId: capturedUserId,
    );
    _inFlightLists[trimmedId] = future;
    return future;
  }

  Future<Either<Failure, List<CourseAnnouncement>>> _fetchAndCacheList({
    required String courseId,
    required String capturedUserId,
  }) async {
    try {
      final models = await remoteDataSource.getAnnouncements(
        courseId,
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final saved = await localDataSource.replaceAnnouncements(
        courseId,
        models,
      );
      _hydratedScopes.add(_scopeKey(capturedUserId, courseId));

      final entities = List<CourseAnnouncement>.unmodifiable(
        saved.map((m) => m.toEntity()),
      );
      _emitListUpdate(courseId, entities);
      return Right(entities);
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    } finally {
      _inFlightLists.remove(courseId);
    }
  }

  @override
  Future<Either<Failure, CourseAnnouncement>> getAnnouncementDetail(
    String courseId,
    String announcementId,
  ) async {
    final trimmedCourseId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.getAnnouncementById(
        trimmedCourseId,
        announcementId.trim(),
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final updatedList = await localDataSource.upsertAnnouncement(
        trimmedCourseId,
        model,
      );
      _emitListUpdate(
        trimmedCourseId,
        List<CourseAnnouncement>.unmodifiable(
          updatedList.map((m) => m.toEntity()),
        ),
      );
      return Right(model.toEntity());
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(trimmedCourseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CourseAnnouncement>> createAnnouncement(
    CreateAnnouncementInput input,
  ) async {
    final courseId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.createAnnouncement(
        input,
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final updatedList = await localDataSource.upsertAnnouncement(
        courseId,
        model,
      );
      _hydratedScopes.add(_scopeKey(capturedUserId, courseId));
      _emitListUpdate(
        courseId,
        List<CourseAnnouncement>.unmodifiable(
          updatedList.map((m) => m.toEntity()),
        ),
      );
      return Right(model.toEntity());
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
  Future<Either<Failure, CourseAnnouncement>> updateAnnouncement(
    UpdateAnnouncementInput input,
  ) async {
    final courseId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.updateAnnouncement(
        input,
        isArabic: _isArabic,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final updatedList = await localDataSource.upsertAnnouncement(
        courseId,
        model,
      );
      _emitListUpdate(
        courseId,
        List<CourseAnnouncement>.unmodifiable(
          updatedList.map((m) => m.toEntity()),
        ),
      );
      return Right(model.toEntity());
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
  Future<Either<Failure, Unit>> deleteAnnouncement(
    String courseId,
    String announcementId,
  ) async {
    final trimmedCourseId = courseId.trim();
    final trimmedAnnId = announcementId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      await remoteDataSource.deleteAnnouncement(trimmedCourseId, trimmedAnnId);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final updatedList = await localDataSource.removeAnnouncement(
        trimmedCourseId,
        trimmedAnnId,
      );
      _commentsDelegate.clearAnnouncementScope(trimmedCourseId, trimmedAnnId);
      _emitListUpdate(
        trimmedCourseId,
        List<CourseAnnouncement>.unmodifiable(
          updatedList.map((m) => m.toEntity()),
        ),
      );
      return const Right(unit);
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(trimmedCourseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<AnnouncementComment>>> getComments(
    String courseId,
    String announcementId, {
    bool forceRefresh = false,
  }) => _commentsDelegate.getComments(
    courseId,
    announcementId,
    forceRefresh: forceRefresh,
  );

  @override
  Future<Either<Failure, AnnouncementComment>> addComment(
    CreateCommentInput input,
  ) => _commentsDelegate.addComment(input);

  @override
  Future<Either<Failure, AnnouncementComment>> updateComment(
    UpdateCommentInput input,
  ) => _commentsDelegate.updateComment(input);

  @override
  Future<Either<Failure, int>> deleteComment(
    String courseId,
    String announcementId,
    String commentId, {
    int deletedCount = 1,
  }) => _commentsDelegate.deleteComment(
    courseId,
    announcementId,
    commentId,
    deletedCount: deletedCount,
  );

  @override
  Future<Either<Failure, Unit>> pinComment(
    String courseId,
    String announcementId,
    String commentId,
  ) => _commentsDelegate.togglePinComment(
    courseId,
    announcementId,
    commentId,
    pin: true,
  );

  @override
  Future<Either<Failure, Unit>> unpinComment(
    String courseId,
    String announcementId,
    String commentId,
  ) => _commentsDelegate.togglePinComment(
    courseId,
    announcementId,
    commentId,
    pin: false,
  );

  void _emitListUpdate(String courseId, List<CourseAnnouncement> items) {
    if (!_updatesController.isClosed) {
      _updatesController.add(
        AnnouncementsCacheUpdate(courseId: courseId, items: items),
      );
    }
  }

  Future<void> _handleCourseRevoked(String courseId) async {
    await securityPurger.purgeCourse(courseId);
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

  Future<void> dispose() async {
    await _announcementsPurgedSub?.cancel();
    await _coursePurgedSub?.cancel();
    await _updatesController.close();
    await _courseRemovedController.close();
  }
}
