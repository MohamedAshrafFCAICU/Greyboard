import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/announcement_comment.dart';
import '../../domain/entities/announcement_comment_tree_helper.dart';
import '../../domain/entities/announcement_inputs.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/repositories/i_announcement_repository.dart';
import '../datasources/announcement_local_data_source.dart';
import '../datasources/announcement_remote_data_source.dart';

/// Offline-first cache, Rule 10 coalescing, and mutation-patching delegate for
/// announcement comments (`announcement_comments_box`), keeping
/// [AnnouncementRepositoryImpl] modular and compact.
class AnnouncementCommentsCacheDelegate {
  final IAnnouncementLocalDataSource localDataSource;
  final IAnnouncementRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final Future<void> Function(String courseId) onCourseRevoked;
  final void Function(String courseId, List<CourseAnnouncement> items)
  onListUpdated;
  final Failure Function(ServerException e) mapServerException;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, List<AnnouncementComment>>>>
  _inFlightComments =
      <String, Future<Either<Failure, List<AnnouncementComment>>>>{};

  AnnouncementCommentsCacheDelegate({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.onCourseRevoked,
    required this.onListUpdated,
    required this.mapServerException,
  });

  String _scopeKey(String userId, String courseId, String announcementId) =>
      '$userId::comments::${courseId.trim()}::${announcementId.trim()}';

  String _inFlightKey(String courseId, String announcementId) =>
      '${courseId.trim()}::${announcementId.trim()}';

  CommentsCacheSnapshot? getCachedCommentsSync(
    String courseId,
    String announcementId,
  ) => localDataSource.getCachedCommentsSync(courseId, announcementId);

  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightComments.clear();
  }

  void clearCourseScopes(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _hydratedScopes.removeWhere((s) => s.contains('::comments::$trimmed::'));
    _inFlightComments.removeWhere((k, _) => k.startsWith('$trimmed::'));
  }

  void clearAnnouncementScope(String courseId, String announcementId) {
    final cId = courseId.trim();
    final aId = announcementId.trim();
    _hydratedScopes.removeWhere((s) => s.endsWith('::comments::$cId::$aId'));
    _inFlightComments.remove(_inFlightKey(cId, aId));
  }

  Future<Either<Failure, List<AnnouncementComment>>> getComments(
    String courseId,
    String announcementId, {
    bool forceRefresh = false,
  }) {
    final cId = courseId.trim();
    final aId = announcementId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, cId, aId);
    final inflightKey = _inFlightKey(cId, aId);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedComments(cId, aId);
      return Future.value(Right(cached));
    }

    if (_inFlightComments.containsKey(inflightKey)) {
      return _inFlightComments[inflightKey]!;
    }

    final future = _fetchAndCacheComments(
      courseId: cId,
      announcementId: aId,
      capturedUserId: capturedUserId,
    );
    _inFlightComments[inflightKey] = future;
    return future;
  }

  Future<Either<Failure, List<AnnouncementComment>>> _fetchAndCacheComments({
    required String courseId,
    required String announcementId,
    required String capturedUserId,
  }) async {
    try {
      final models = await remoteDataSource.getComments(
        courseId,
        announcementId,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final saved = await localDataSource.replaceComments(
        courseId,
        announcementId,
        models,
      );
      _hydratedScopes.add(_scopeKey(capturedUserId, courseId, announcementId));
      return Right(saved);
    } on CourseAccessRevokedException catch (e) {
      await onCourseRevoked(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    } finally {
      _inFlightComments.remove(_inFlightKey(courseId, announcementId));
    }
  }

  Future<Either<Failure, AnnouncementComment>> addComment(
    CreateCommentInput input,
  ) async {
    final courseId = input.courseId.trim();
    final announcementId = input.announcementId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.addComment(input);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final created = model.toEntity();
      final current = localDataSource.getCachedComments(
        courseId,
        announcementId,
      );
      final patched = AnnouncementCommentTreeHelper.insertNode(
        current,
        created,
      );
      await localDataSource.saveCommentsSnapshot(
        courseId,
        announcementId,
        patched,
      );

      final updatedList = await localDataSource.adjustCommentCount(
        courseId,
        announcementId,
        1,
      );
      onListUpdated(
        courseId,
        List<CourseAnnouncement>.unmodifiable(
          updatedList.map((m) => m.toEntity()),
        ),
      );
      return Right(created);
    } on CourseAccessRevokedException catch (e) {
      await onCourseRevoked(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<Either<Failure, AnnouncementComment>> updateComment(
    UpdateCommentInput input,
  ) async {
    final courseId = input.courseId.trim();
    final announcementId = input.announcementId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.updateComment(input);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final updated = model.toEntity();
      final current = localDataSource.getCachedComments(
        courseId,
        announcementId,
      );
      final patched = AnnouncementCommentTreeHelper.updateNode(
        current,
        updated.id,
        (existing) =>
            existing.copyWith(content: updated.content, isEdited: true),
      );
      await localDataSource.saveCommentsSnapshot(
        courseId,
        announcementId,
        patched,
      );
      return Right(updated);
    } on CourseAccessRevokedException catch (e) {
      await onCourseRevoked(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<Either<Failure, int>> deleteComment(
    String courseId,
    String announcementId,
    String commentId, {
    int deletedCount = 1,
  }) async {
    final trimmedCourseId = courseId.trim();
    final trimmedAnnId = announcementId.trim();
    final trimmedCommentId = commentId.trim();
    final capturedUserId = storageService.activeUserId;
    final effectiveCount = deletedCount < 1 ? 1 : deletedCount;
    try {
      await remoteDataSource.deleteComment(
        trimmedCourseId,
        trimmedAnnId,
        trimmedCommentId,
      );
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current = localDataSource.getCachedComments(
        trimmedCourseId,
        trimmedAnnId,
      );
      final patched = AnnouncementCommentTreeHelper.removeNode(
        current,
        trimmedCommentId,
      );
      await localDataSource.saveCommentsSnapshot(
        trimmedCourseId,
        trimmedAnnId,
        patched,
      );

      final updatedList = await localDataSource.adjustCommentCount(
        trimmedCourseId,
        trimmedAnnId,
        -effectiveCount,
      );
      onListUpdated(
        trimmedCourseId,
        List<CourseAnnouncement>.unmodifiable(
          updatedList.map((m) => m.toEntity()),
        ),
      );
      return Right(effectiveCount);
    } on CourseAccessRevokedException catch (e) {
      await onCourseRevoked(trimmedCourseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<Either<Failure, Unit>> togglePinComment(
    String courseId,
    String announcementId,
    String commentId, {
    required bool pin,
  }) async {
    final trimmedCourseId = courseId.trim();
    final trimmedAnnId = announcementId.trim();
    final trimmedCommentId = commentId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      if (pin) {
        await remoteDataSource.pinComment(
          trimmedCourseId,
          trimmedAnnId,
          trimmedCommentId,
        );
      } else {
        await remoteDataSource.unpinComment(
          trimmedCourseId,
          trimmedAnnId,
          trimmedCommentId,
        );
      }
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current = localDataSource.getCachedComments(
        trimmedCourseId,
        trimmedAnnId,
      );
      final updated = AnnouncementCommentTreeHelper.updateNode(
        current,
        trimmedCommentId,
        (existing) => existing.copyWith(isPinned: pin),
      );
      final sorted = AnnouncementCommentTreeHelper.sortTopLevel(updated);
      await localDataSource.saveCommentsSnapshot(
        trimmedCourseId,
        trimmedAnnId,
        sorted,
      );
      return const Right(unit);
    } on CourseAccessRevokedException catch (e) {
      await onCourseRevoked(trimmedCourseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
