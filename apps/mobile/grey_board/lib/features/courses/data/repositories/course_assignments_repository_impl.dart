import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/entities/course_assignment_inputs.dart';
import '../../domain/repositories/i_course_assignments_repository.dart';
import '../datasources/course_assignments_local_data_source.dart';
import '../datasources/course_assignments_remote_data_source.dart';
import '../datasources/course_assignments_remote_helper.dart';
import '../models/course_assignment_model.dart';

part 'course_assignments_repository_grading_part.dart';

/// Tier-2 Encrypted SWR + Tier-3 Security-Locked repository for Course
/// Assignments & Student Submissions.
class CourseAssignmentsRepositoryImpl implements ICourseAssignmentsRepository {
  final ICourseAssignmentsLocalDataSource localDataSource;
  final ICourseAssignmentsRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedScopes = <String>{};
  final Set<String> _hydratedMySubmissionScopes = <String>{};
  final Map<String, List<AssignmentSubmissionListItem>> _submissionsRamCache =
      <String, List<AssignmentSubmissionListItem>>{};
  final Map<String, InstructorSubmissionDetail> _submissionDetailRamCache =
      <String, InstructorSubmissionDetail>{};
  final Map<String, PlagiarismReport> _plagiarismReportRamCache =
      <String, PlagiarismReport>{};
  final Map<String, Future<Either<Failure, List<CourseAssignment>>>>
  _inFlightLoads = <String, Future<Either<Failure, List<CourseAssignment>>>>{};
  final StreamController<CourseAssignmentsCacheUpdate> _updatesController =
      StreamController<CourseAssignmentsCacheUpdate>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _classworkPurgedSub;
  StreamSubscription<String>? _coursePurgedSub;

  CourseAssignmentsRepositoryImpl({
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
    _emitUpdate(
      trimmed,
      const <CourseAssignment>[],
      const <String, StudentAssignmentSubmission?>{},
    );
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
      (s) => s.contains('::assignments::') && s.endsWith('::$courseId'),
    );
    _hydratedMySubmissionScopes.removeWhere(
      (s) => s.contains('::my_sub::$courseId::'),
    );
    _submissionsRamCache.removeWhere(
      (k, _) => k.contains('::subs::$courseId::'),
    );
    _submissionDetailRamCache.removeWhere(
      (k, _) => k.contains('::sub_detail::$courseId::'),
    );
    _plagiarismReportRamCache.removeWhere(
      (k, _) => k.contains('::plag::$courseId::'),
    );
    _inFlightLoads.remove(courseId);
  }

  void _clearAssignmentRamCaches(String courseId, String assignmentId) {
    _hydratedMySubmissionScopes.removeWhere(
      (s) => s.endsWith('::my_sub::$courseId::$assignmentId'),
    );
    _submissionsRamCache.removeWhere(
      (k, _) => k.endsWith('::subs::$courseId::$assignmentId'),
    );
    _submissionDetailRamCache.removeWhere(
      (k, _) => k.contains('::sub_detail::$courseId::$assignmentId::'),
    );
    _plagiarismReportRamCache.removeWhere(
      (k, _) => k.contains('::plag::$courseId::$assignmentId::'),
    );
  }

  @override
  CourseAssignmentsCacheSnapshot? getCachedAssignmentsSync(String courseId) =>
      localDataSource.getCachedAssignmentsSync(courseId);

  @override
  List<AssignmentSubmissionListItem>? getCachedAssignmentSubmissionsSync(
    String courseId,
    String assignmentId,
  ) => _getCachedSubmissionsSyncImpl(courseId, assignmentId);

  @override
  InstructorSubmissionDetail? getCachedSubmissionDetailSync(
    String courseId,
    String assignmentId,
    String submissionId,
  ) => _getCachedSubmissionDetailSyncImpl(courseId, assignmentId, submissionId);

  @override
  PlagiarismReport? getCachedPlagiarismReportSync(
    String courseId,
    String assignmentId,
    String submissionId,
  ) => _getCachedPlagiarismReportSyncImpl(courseId, assignmentId, submissionId);

  @override
  Stream<CourseAssignmentsCacheUpdate> get assignmentsUpdates =>
      _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _hydratedMySubmissionScopes.clear();
    _submissionsRamCache.clear();
    _submissionDetailRamCache.clear();
    _plagiarismReportRamCache.clear();
    _inFlightLoads.clear();
  }

  String _scopeKey(String userId, String courseId) =>
      '$userId::assignments::${courseId.trim()}';

  String _mySubScopeKey(String userId, String courseId, String assignmentId) =>
      '$userId::my_sub::${courseId.trim()}::${assignmentId.trim()}';

  bool _sessionChanged(String capturedUserId) =>
      capturedUserId.isEmpty || storageService.activeUserId != capturedUserId;

  bool get _isArabic {
    try {
      return storageService.getLanguage().toLowerCase() == 'ar';
    } catch (_) {
      return false;
    }
  }

  List<CourseAssignment> _toEntities(List<CourseAssignmentModel> models) =>
      List<CourseAssignment>.unmodifiable(models.map((m) => m.toEntity()));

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

  void _assertSession(String capturedUserId) {
    if (_sessionChanged(capturedUserId)) {
      throw const _SessionChangedException();
    }
  }

  @override
  Future<Either<Failure, List<CourseAssignment>>> getAssignments(
    String courseId, {
    bool forceRefresh = false,
  }) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, trimmedId);

    if (forceRefresh) {
      _hydratedMySubmissionScopes.removeWhere(
        (s) => s.contains('::my_sub::$trimmedId::'),
      );
    }

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      return Future.value(
        Right(_toEntities(localDataSource.getCachedAssignments(trimmedId))),
      );
    }

    if (!forceRefresh && _inFlightLoads.containsKey(trimmedId)) {
      return _inFlightLoads[trimmedId]!;
    }

    final future = _fetchAndCacheList(trimmedId);
    if (!forceRefresh) {
      _inFlightLoads[trimmedId] = future;
    }
    return future;
  }

  Future<Either<Failure, List<CourseAssignment>>> _fetchAndCacheList(
    String courseId,
  ) async {
    try {
      return await _runGuarded(courseId, (capturedUserId) async {
        final models = await remoteDataSource.getAssignments(
          courseId,
          isArabic: _isArabic,
        );
        _assertSession(capturedUserId);
        final saved = await localDataSource.replaceAssignments(
          courseId,
          models,
        );
        _hydratedScopes.add(_scopeKey(capturedUserId, courseId));
        final entities = _toEntities(saved);
        _emitUpdate(
          courseId,
          entities,
          localDataSource.getCachedMySubmissions(courseId),
        );
        return entities;
      });
    } finally {
      _inFlightLoads.remove(courseId);
    }
  }

  @override
  Future<Either<Failure, CourseAssignment>> getAssignmentDetail(
    String courseId,
    String assignmentId,
  ) => _runGuarded(courseId, (capturedUserId) async {
    final cId = courseId.trim();
    final model = await remoteDataSource.getAssignmentDetail(
      cId,
      assignmentId.trim(),
      isArabic: _isArabic,
    );
    _assertSession(capturedUserId);
    final updated = await localDataSource.upsertAssignment(cId, model);
    _emitUpdate(
      cId,
      _toEntities(updated),
      localDataSource.getCachedMySubmissions(cId),
    );
    return model.toEntity();
  });

  @override
  Future<Either<Failure, CourseAssignment>> createAssignment(
    CreateAssignmentInput input,
  ) => _runGuarded(input.courseId, (capturedUserId) async {
    final cId = input.courseId.trim();
    final model = await remoteDataSource.createAssignment(
      input,
      isArabic: _isArabic,
    );
    _assertSession(capturedUserId);
    final updated = await localDataSource.upsertAssignment(cId, model);
    _hydratedScopes.add(_scopeKey(capturedUserId, cId));
    _emitUpdate(
      cId,
      _toEntities(updated),
      localDataSource.getCachedMySubmissions(cId),
    );
    securityPurger.notifyCourseCalendarInvalidated(cId);
    return model.toEntity();
  });

  @override
  Future<Either<Failure, CourseAssignment>> updateAssignment(
    UpdateAssignmentInput input,
  ) => _runGuarded(input.courseId, (capturedUserId) async {
    final cId = input.courseId.trim();
    final model = await remoteDataSource.updateAssignment(
      input,
      isArabic: _isArabic,
    );
    _assertSession(capturedUserId);
    final updated = await localDataSource.upsertAssignment(cId, model);
    _emitUpdate(
      cId,
      _toEntities(updated),
      localDataSource.getCachedMySubmissions(cId),
    );
    securityPurger.notifyCourseCalendarInvalidated(cId);
    return model.toEntity();
  });

  @override
  Future<Either<Failure, Unit>> deleteAssignment(
    String courseId,
    String assignmentId,
  ) => _runGuarded(courseId, (capturedUserId) async {
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    await remoteDataSource.deleteAssignment(cId, aId);
    _assertSession(capturedUserId);
    _clearAssignmentRamCaches(cId, aId);
    final updated = await localDataSource.removeAssignment(cId, aId);
    _emitUpdate(
      cId,
      _toEntities(updated),
      localDataSource.getCachedMySubmissions(cId),
    );
    securityPurger.notifyCourseCalendarInvalidated(cId);
    securityPurger.notifyCourseGradesInvalidated(cId);
    return unit;
  });

  @override
  Future<Either<Failure, StudentAssignmentSubmission?>> getMySubmission(
    String courseId,
    String assignmentId, {
    bool forceRefresh = false,
  }) {
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _mySubScopeKey(capturedUserId, cId, aId);
    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedMySubmissionScopes.contains(scope)) {
      return Future.value(
        Right(localDataSource.getCachedMySubmissions(cId)[aId]),
      );
    }
    return _runGuarded(cId, (guardedUserId) async {
      final model = await remoteDataSource.getMySubmission(cId, aId);
      _assertSession(guardedUserId);
      final subs = await localDataSource.saveMySubmission(cId, aId, model);
      _hydratedMySubmissionScopes.add(_mySubScopeKey(guardedUserId, cId, aId));
      _emitUpdate(
        cId,
        _toEntities(localDataSource.getCachedAssignments(cId)),
        subs,
      );
      return model?.toEntity();
    });
  }

  @override
  Future<Either<Failure, StudentAssignmentSubmission>> submitAssignment(
    SubmitAssignmentInput input,
  ) => _runGuarded(input.courseId, (capturedUserId) async {
    final cId = input.courseId.trim();
    final aId = input.assignmentId.trim();
    final model = await remoteDataSource.submitAssignment(input);
    _assertSession(capturedUserId);
    final prevSub = localDataSource.getCachedMySubmissions(cId)[aId];
    final subs = await localDataSource.saveMySubmission(cId, aId, model);
    _hydratedMySubmissionScopes.add(_mySubScopeKey(capturedUserId, cId, aId));
    final updatedList = prevSub == null || !prevSub.isSubmitted
        ? await localDataSource.adjustSubmissionCount(cId, aId, 1)
        : localDataSource.getCachedAssignments(cId);
    _emitUpdate(cId, _toEntities(updatedList), subs);
    return model.toEntity();
  });

  @override
  Future<Either<Failure, Unit>> deleteMySubmission(
    String courseId,
    String assignmentId,
  ) => _runGuarded(courseId, (capturedUserId) async {
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    await remoteDataSource.deleteMySubmission(cId, aId);
    _assertSession(capturedUserId);
    final prevSub = localDataSource.getCachedMySubmissions(cId)[aId];
    final subs = await localDataSource.saveMySubmission(cId, aId, null);
    _hydratedMySubmissionScopes.add(_mySubScopeKey(capturedUserId, cId, aId));
    final updatedList = prevSub != null && prevSub.isSubmitted
        ? await localDataSource.adjustSubmissionCount(cId, aId, -1)
        : localDataSource.getCachedAssignments(cId);
    _emitUpdate(cId, _toEntities(updatedList), subs);
    return unit;
  });

  @override
  Future<Either<Failure, List<AssignmentSubmissionListItem>>>
  getAssignmentSubmissions(
    String courseId,
    String assignmentId, {
    bool forceRefresh = false,
  }) => _getAssignmentSubmissionsImpl(
    courseId,
    assignmentId,
    forceRefresh: forceRefresh,
  );

  @override
  Future<Either<Failure, InstructorSubmissionDetail>>
  getInstructorSubmissionDetail(
    String courseId,
    String assignmentId,
    String submissionId, {
    bool forceRefresh = false,
  }) => _getInstructorSubmissionDetailImpl(
    courseId,
    assignmentId,
    submissionId,
    forceRefresh: forceRefresh,
  );

  @override
  Future<Either<Failure, Unit>> gradeSubmission(
    GradeAssignmentSubmissionInput input,
  ) => _gradeSubmissionImpl(input);

  @override
  Future<Either<Failure, Unit>> publishGrades(
    String courseId,
    String assignmentId,
  ) => _publishGradesImpl(courseId, assignmentId);

  @override
  Future<Either<Failure, PlagiarismReport>> getPlagiarismReport(
    String courseId,
    String assignmentId,
    String submissionId, {
    bool forceRefresh = false,
  }) => _getPlagiarismReportImpl(
    courseId,
    assignmentId,
    submissionId,
    forceRefresh: forceRefresh,
  );

  @override
  Future<Either<Failure, Unit>> updatePlagiarismStatus(
    UpdatePlagiarismStatusInput input,
  ) => _updatePlagiarismStatusImpl(input);

  void _emitUpdate(
    String courseId,
    List<CourseAssignment> assignments,
    Map<String, StudentAssignmentSubmission?> mySubmissions,
  ) {
    if (!_updatesController.isClosed) {
      _updatesController.add(
        CourseAssignmentsCacheUpdate(
          courseId: courseId,
          assignments: assignments,
          mySubmissionsByAssignmentId: mySubmissions,
        ),
      );
    }
  }

  Future<void> _handleCourseRevoked(String courseId) async {
    _clearScopesForCourse(courseId);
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
    final msg = e.message;
    final lower = msg.toLowerCase();
    final isPassiveOffline =
        e.statusCode == null &&
        e.errorCode == null &&
        (lower.contains('no internet') ||
            lower.contains('connection') ||
            lower.contains('timed out') ||
            lower.contains('timeout') ||
            lower.contains('network') ||
            lower.contains('اتصال') ||
            lower.contains('الإنترنت') ||
            lower.contains('مهلة'));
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
