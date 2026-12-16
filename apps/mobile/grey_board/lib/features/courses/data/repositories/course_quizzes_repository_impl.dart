import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/field_update.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/entities/course_quiz_inputs.dart';
import '../../domain/entities/quiz_grading_inputs.dart';
import '../../domain/entities/quiz_submission.dart';
import '../../domain/repositories/i_course_quizzes_repository.dart';
import '../datasources/course_quizzes_local_data_source.dart';
import '../datasources/course_quizzes_remote_data_source.dart';
import '../datasources/course_quizzes_remote_helper.dart';
import '../models/course_quiz_model.dart';

part 'course_quizzes_repository_grading_part.dart';

/// Tier-2 Encrypted SWR + Tier-3 Security-Locked repository for Course Quizzes.
///
/// Stores strictly safe [CourseQuiz] list metadata in `quizzes_box`; keeps
/// [QuizDetail] questions/options/answers strictly in Tier-1 RAM only.
class CourseQuizzesRepositoryImpl implements ICourseQuizzesRepository {
  final ICourseQuizzesLocalDataSource localDataSource;
  final ICourseQuizzesRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, List<CourseQuiz>>>> _inFlightLoads =
      <String, Future<Either<Failure, List<CourseQuiz>>>>{};
  // Strictly Tier-1 RAM-only caches; never persisted to Hive.
  final Map<String, QuizDetail> _quizDetailRamCache = <String, QuizDetail>{};
  final Map<String, List<QuizSubmissionListItem>> _quizSubmissionsRamCache =
      <String, List<QuizSubmissionListItem>>{};
  final Map<String, QuizSubmissionDetail> _quizSubmissionDetailRamCache =
      <String, QuizSubmissionDetail>{};
  final Map<String, CheatingDetectionReport> _cheatingReportRamCache =
      <String, CheatingDetectionReport>{};
  final Map<String, List<ViolationCaptureItem>> _violationCapturesRamCache =
      <String, List<ViolationCaptureItem>>{};
  final Map<String, Uint8List> _violationCaptureBytesRamCache =
      <String, Uint8List>{};
  final StreamController<CourseQuizzesCacheUpdate> _updatesController =
      StreamController<CourseQuizzesCacheUpdate>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _classworkPurgedSub;
  StreamSubscription<String>? _coursePurgedSub;

  CourseQuizzesRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.securityPurger,
  }) {
    _classworkPurgedSub = securityPurger.classworkPurgedEvents.listen(
      _onClassworkPurged,
    );
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCoursePurged,
    );
  }

  void _onClassworkPurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
    unawaited(localDataSource.clearHydrationFlag(trimmed));
    _emitUpdate(trimmed, const <CourseQuiz>[]);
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
      (s) => s.contains('::quizzes::') && s.endsWith('::$courseId'),
    );
    _clearQuizDetailCacheForCourse(courseId);
    _inFlightLoads.remove(courseId);
  }

  void _clearQuizDetailCacheForCourse(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _quizDetailRamCache.removeWhere(
      (k, _) => k.contains('::quiz_detail::$trimmed::'),
    );
    _quizSubmissionsRamCache.removeWhere(
      (k, _) => k.contains('::quiz_subs::$trimmed::'),
    );
    _quizSubmissionDetailRamCache.removeWhere(
      (k, _) => k.contains('::quiz_sub_detail::$trimmed::'),
    );
    _cheatingReportRamCache.removeWhere(
      (k, _) => k.contains('::quiz_report::$trimmed::'),
    );
    _violationCapturesRamCache.removeWhere(
      (k, _) => k.contains('::quiz_captures::$trimmed::'),
    );
    _violationCaptureBytesRamCache.removeWhere(
      (k, _) => k.contains('::quiz_capture_bytes::$trimmed::'),
    );
  }

  void _clearQuizDetailCacheEntry(String courseId, String quizId) {
    final cId = courseId.trim();
    final qId = quizId.trim();
    if (cId.isEmpty || qId.isEmpty) return;
    _quizDetailRamCache.removeWhere(
      (k, _) => k.endsWith('::quiz_detail::$cId::$qId'),
    );
    _quizSubmissionsRamCache.removeWhere(
      (k, _) => k.endsWith('::quiz_subs::$cId::$qId'),
    );
    _quizSubmissionDetailRamCache.removeWhere(
      (k, _) => k.contains('::quiz_sub_detail::$cId::$qId::'),
    );
    _clearProctoringSessionCachesImpl(cId, qId);
  }

  @override
  CourseQuizzesCacheSnapshot? getCachedQuizzesSync(String courseId) =>
      localDataSource.getCachedQuizzesSync(courseId);

  @override
  QuizDetail? getCachedQuizDetailSync(String courseId, String quizId) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final qId = quizId.trim();
    if (userId.isEmpty || cId.isEmpty || qId.isEmpty) return null;
    return _quizDetailRamCache[_quizDetailCacheKey(userId, cId, qId)];
  }

  @override
  Stream<CourseQuizzesCacheUpdate> get quizzesUpdates =>
      _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightLoads.clear();
    _quizDetailRamCache.clear();
    _quizSubmissionsRamCache.clear();
    _quizSubmissionDetailRamCache.clear();
    _cheatingReportRamCache.clear();
    _violationCapturesRamCache.clear();
    _violationCaptureBytesRamCache.clear();
  }

  String _scopeKey(String userId, String courseId) =>
      '$userId::quizzes::${courseId.trim()}';

  String _quizDetailCacheKey(String userId, String courseId, String quizId) =>
      '$userId::quiz_detail::${courseId.trim()}::${quizId.trim()}';

  bool _sessionChanged(String capturedUserId) =>
      capturedUserId.isEmpty || storageService.activeUserId != capturedUserId;

  bool get _isArabic {
    try {
      return storageService.getLanguage().toLowerCase() == 'ar';
    } catch (_) {
      return false;
    }
  }

  List<CourseQuiz> _toEntities(List<CourseQuizModel> models) =>
      List<CourseQuiz>.unmodifiable(models.map((m) => m.toEntity()));

  void _assertSession(String capturedUserId) {
    if (_sessionChanged(capturedUserId)) {
      throw const _SessionChangedException();
    }
  }

  Future<Either<Failure, T>> _runGuarded<T>(
    String courseId,
    Future<T> Function(String capturedUserId) action,
  ) async {
    final cId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      final result = await action(capturedUserId);
      return Right(result);
    } on _SessionChangedException {
      return const Left(CacheFailure('Session changed mid-flight.'));
    } on MediaValidationFailure catch (e) {
      return Left(_mapMediaFailure(e));
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(cId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<CourseQuiz>>> getQuizzes(
    String courseId, {
    bool forceRefresh = false,
  }) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, trimmedId);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      return Future.value(
        Right(_toEntities(localDataSource.getCachedQuizzes(trimmedId))),
      );
    }

    if (!forceRefresh && _inFlightLoads.containsKey(trimmedId)) {
      return _inFlightLoads[trimmedId]!;
    }

    final future = _fetchAndCacheList(trimmedId, forceRefresh: forceRefresh);
    if (!forceRefresh) {
      _inFlightLoads[trimmedId] = future;
    }
    return future;
  }

  Future<Either<Failure, List<CourseQuiz>>> _fetchAndCacheList(
    String courseId, {
    bool forceRefresh = false,
  }) async {
    try {
      return await _runGuarded(courseId, (capturedUserId) async {
        final models = await remoteDataSource.getQuizzes(
          courseId,
          isArabic: _isArabic,
        );
        _assertSession(capturedUserId);
        if (forceRefresh) {
          _clearQuizDetailCacheForCourse(courseId);
        }
        final saved = await localDataSource.replaceQuizzes(courseId, models);
        _hydratedScopes.add(_scopeKey(capturedUserId, courseId));
        final entities = _toEntities(saved);
        _emitUpdate(courseId, entities);
        return entities;
      });
    } finally {
      _inFlightLoads.remove(courseId);
    }
  }

  @override
  Future<Either<Failure, QuizDetail>> getQuizDetail(
    String courseId,
    String quizId, {
    bool forceRefresh = false,
    bool useRamCache = false,
  }) {
    final cId = courseId.trim();
    final qId = quizId.trim();
    final capturedUserId = storageService.activeUserId;
    if (useRamCache && !forceRefresh && capturedUserId.isNotEmpty) {
      final cached =
          _quizDetailRamCache[_quizDetailCacheKey(capturedUserId, cId, qId)];
      if (cached != null) {
        return Future.value(Right(cached));
      }
    }
    return _runGuarded(cId, (activeUser) async {
      final model = await remoteDataSource.getQuizDetail(
        cId,
        qId,
        isArabic: _isArabic,
      );
      _assertSession(activeUser);
      final entity = model.toEntity();
      if (useRamCache) {
        _quizDetailRamCache[_quizDetailCacheKey(activeUser, cId, qId)] = entity;
      }
      return entity;
    });
  }

  @override
  Future<Either<Failure, Unit>> createQuiz(CreateQuizInput input) =>
      _runGuarded(input.courseId, (capturedUserId) async {
        final cId = input.courseId.trim();
        await remoteDataSource.createQuiz(input);
        _assertSession(capturedUserId);
        securityPurger.notifyCourseCalendarInvalidated(cId);
        await _syncListAfterMutation(cId, capturedUserId);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> updateQuiz(UpdateQuizInput input) =>
      _runGuarded(input.courseId, (capturedUserId) async {
        final cId = input.courseId.trim();
        await remoteDataSource.updateQuiz(input);
        _assertSession(capturedUserId);
        _clearQuizDetailCacheEntry(cId, input.quizId);
        securityPurger.notifyCourseCalendarInvalidated(cId);
        await _syncListAfterMutation(cId, capturedUserId);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> deleteQuiz(String courseId, String quizId) =>
      _runGuarded(courseId, (capturedUserId) async {
        final cId = courseId.trim();
        final qId = quizId.trim();
        await remoteDataSource.deleteQuiz(cId, qId);
        _assertSession(capturedUserId);
        _clearQuizDetailCacheEntry(cId, qId);
        final updated = await localDataSource.removeQuiz(cId, qId);
        _emitUpdate(cId, _toEntities(updated));
        securityPurger.notifyCourseCalendarInvalidated(cId);
        securityPurger.notifyCourseGradesInvalidated(cId);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> submitQuiz(SubmitQuizInput input) async {
    final cId = input.courseId.trim();
    final qId = input.quizId.trim();
    final capturedUserId = storageService.activeUserId;
    try {
      await remoteDataSource.submitQuiz(input);
      _assertSession(capturedUserId);
      final updated = await localDataSource.markQuizSubmitted(cId, qId);
      _emitUpdate(cId, _toEntities(updated));
      return const Right(unit);
    } on _SessionChangedException {
      return const Left(CacheFailure('Session changed mid-flight.'));
    } on MediaValidationFailure catch (e) {
      return Left(_mapMediaFailure(e));
    } on CourseAccessRevokedException catch (e) {
      await _handleCourseRevoked(cId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      if (e.errorCode ==
              CourseQuizzesRemoteDataSourceImpl.alreadySubmittedErrorCode &&
          !_sessionChanged(capturedUserId)) {
        final updated = await localDataSource.markQuizSubmitted(cId, qId);
        _emitUpdate(cId, _toEntities(updated));
      }
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  List<QuizSubmissionListItem>? getCachedQuizSubmissionsSync(
    String courseId,
    String quizId,
  ) => _getCachedQuizSubmissionsSyncImpl(courseId, quizId);

  @override
  QuizSubmissionDetail? getCachedQuizSubmissionDetailSync(
    String courseId,
    String quizId,
    String submissionId,
  ) => _getCachedQuizSubmissionDetailSyncImpl(courseId, quizId, submissionId);

  @override
  CheatingDetectionReport? getCachedCheatingReportSync(
    String courseId,
    String quizId,
    String submissionId,
  ) => _getCachedCheatingReportSyncImpl(courseId, quizId, submissionId);

  @override
  List<ViolationCaptureItem>? getCachedViolationCapturesSync(
    String courseId,
    String quizId,
    String submissionId,
  ) => _getCachedViolationCapturesSyncImpl(courseId, quizId, submissionId);

  @override
  void clearProctoringSessionCaches(String courseId, String quizId) =>
      _clearProctoringSessionCachesImpl(courseId, quizId);

  @override
  Future<Either<Failure, List<QuizSubmissionListItem>>> getQuizSubmissions(
    String courseId,
    String quizId, {
    bool forceRefresh = false,
  }) => _getQuizSubmissionsImpl(courseId, quizId, forceRefresh: forceRefresh);

  @override
  Future<Either<Failure, QuizSubmissionDetail>> getQuizSubmissionDetail(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) => _getQuizSubmissionDetailImpl(
    courseId,
    quizId,
    submissionId,
    forceRefresh: forceRefresh,
  );

  @override
  Future<Either<Failure, Unit>> gradeQuestionAnswer(
    GradeQuizQuestionAnswerInput input,
  ) => _gradeQuestionAnswerImpl(input);

  @override
  Future<Either<Failure, Unit>> gradeQuizSubmission(
    GradeQuizSubmissionInput input,
  ) => _gradeQuizSubmissionImpl(input);

  @override
  Future<Either<Failure, Unit>> publishQuizGrades(
    String courseId,
    String quizId,
  ) => _publishQuizGradesImpl(courseId, quizId);

  @override
  Future<Either<Failure, CheatingDetectionReport>> getCheatingDetectionReport(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) => _getCheatingDetectionReportImpl(
    courseId,
    quizId,
    submissionId,
    forceRefresh: forceRefresh,
  );

  @override
  Future<Either<Failure, List<ViolationCaptureItem>>> getViolationCaptures(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) => _getViolationCapturesImpl(
    courseId,
    quizId,
    submissionId,
    forceRefresh: forceRefresh,
  );

  @override
  Future<Either<Failure, Uint8List>> getViolationCaptureBytes(
    String courseId,
    String quizId,
    String fileName,
  ) => _getViolationCaptureBytesImpl(courseId, quizId, fileName);

  Future<void> _syncListAfterMutation(
    String courseId,
    String capturedUserId,
  ) async {
    try {
      final models = await remoteDataSource.getQuizzes(
        courseId,
        isArabic: _isArabic,
      );
      if (_sessionChanged(capturedUserId)) return;
      final saved = await localDataSource.replaceQuizzes(courseId, models);
      _hydratedScopes.add(_scopeKey(capturedUserId, courseId));
      _emitUpdate(courseId, _toEntities(saved));
    } catch (_) {
      _hydratedScopes.remove(_scopeKey(capturedUserId, courseId));
    }
  }

  void _emitUpdate(String courseId, List<CourseQuiz> quizzes) {
    if (_updatesController.isClosed) return;
    _updatesController.add(
      CourseQuizzesCacheUpdate(courseId: courseId, quizzes: quizzes),
    );
  }

  Future<void> _handleCourseRevoked(String courseId) async {
    _clearScopesForCourse(courseId);
    await securityPurger.purgeCourse(courseId);
  }

  Failure _mapServerException(ServerException e) {
    final msg = e.message;
    final lower = msg.toLowerCase();
    final isPassiveOffline =
        e.statusCode == null &&
        (lower.contains('no internet') ||
            lower.contains('connection') ||
            lower.contains('timed out') ||
            lower.contains('timeout') ||
            lower.contains('network'));
    if (isPassiveOffline) {
      return NetworkFailure(msg);
    }
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(msg, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 401) return AuthFailure(msg);
    if (e.statusCode == 404 && e.errorCode == null) {
      return NotFoundFailure(msg);
    }
    return ServerFailure(msg, e.errorCode, e.statusCode);
  }

  Failure _mapMediaFailure(MediaValidationFailure failure) {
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

  Future<void> dispose() async {
    await _classworkPurgedSub?.cancel();
    await _coursePurgedSub?.cancel();
    await _updatesController.close();
    await _courseRemovedController.close();
  }
}

class _SessionChangedException implements Exception {
  const _SessionChangedException();
}
