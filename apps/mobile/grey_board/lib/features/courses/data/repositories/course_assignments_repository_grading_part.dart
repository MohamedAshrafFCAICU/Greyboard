part of 'course_assignments_repository_impl.dart';

extension _CourseAssignmentsRepositoryGradingExt
    on CourseAssignmentsRepositoryImpl {
  String _submissionsRamKey(
    String userId,
    String courseId,
    String assignmentId,
  ) => '$userId::subs::${courseId.trim()}::${assignmentId.trim()}';

  String _detailRamKey(
    String userId,
    String courseId,
    String assignmentId,
    String submissionId,
  ) =>
      '$userId::sub_detail::${courseId.trim()}::${assignmentId.trim()}::${submissionId.trim()}';

  String _plagiarismRamKey(
    String userId,
    String courseId,
    String assignmentId,
    String submissionId,
  ) =>
      '$userId::plag::${courseId.trim()}::${assignmentId.trim()}::${submissionId.trim()}';

  List<AssignmentSubmissionListItem>? _getCachedSubmissionsSyncImpl(
    String courseId,
    String assignmentId,
  ) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    if (userId.isEmpty || cId.isEmpty || aId.isEmpty) return null;
    return _submissionsRamCache[_submissionsRamKey(userId, cId, aId)];
  }

  InstructorSubmissionDetail? _getCachedSubmissionDetailSyncImpl(
    String courseId,
    String assignmentId,
    String submissionId,
  ) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    final sId = submissionId.trim();
    if (userId.isEmpty || cId.isEmpty || aId.isEmpty || sId.isEmpty) {
      return null;
    }
    return _submissionDetailRamCache[_detailRamKey(userId, cId, aId, sId)];
  }

  PlagiarismReport? _getCachedPlagiarismReportSyncImpl(
    String courseId,
    String assignmentId,
    String submissionId,
  ) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    final sId = submissionId.trim();
    if (userId.isEmpty || cId.isEmpty || aId.isEmpty || sId.isEmpty) {
      return null;
    }
    return _plagiarismReportRamCache[_plagiarismRamKey(userId, cId, aId, sId)];
  }

  Future<Either<Failure, List<AssignmentSubmissionListItem>>>
  _getAssignmentSubmissionsImpl(
    String courseId,
    String assignmentId, {
    bool forceRefresh = false,
  }) => _runGuarded(courseId, (capturedUserId) async {
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    if (forceRefresh) {
      _submissionDetailRamCache.removeWhere(
        (k, _) => k.contains('::sub_detail::$cId::$aId::'),
      );
      _plagiarismReportRamCache.removeWhere(
        (k, _) => k.contains('::plag::$cId::$aId::'),
      );
    }
    final models = await remoteDataSource.getAssignmentSubmissions(cId, aId);
    _assertSession(capturedUserId);
    final list = List<AssignmentSubmissionListItem>.unmodifiable(
      models.map((m) => m.toEntity()),
    );
    _submissionsRamCache[_submissionsRamKey(capturedUserId, cId, aId)] = list;
    return list;
  });

  Future<Either<Failure, InstructorSubmissionDetail>>
  _getInstructorSubmissionDetailImpl(
    String courseId,
    String assignmentId,
    String submissionId, {
    bool forceRefresh = false,
  }) {
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    final sId = submissionId.trim();
    final userId = storageService.activeUserId;
    final key = _detailRamKey(userId, cId, aId, sId);
    final cached = _submissionDetailRamCache[key];
    if (!forceRefresh && userId.isNotEmpty && cached != null) {
      return Future.value(Right(cached));
    }
    return _runGuarded(cId, (capturedUserId) async {
      final model = await remoteDataSource.getInstructorSubmissionDetail(
        cId,
        aId,
        sId,
      );
      _assertSession(capturedUserId);
      final entity = model.toEntity();
      _submissionDetailRamCache[_detailRamKey(capturedUserId, cId, aId, sId)] =
          entity;
      return entity;
    });
  }

  Future<Either<Failure, Unit>> _gradeSubmissionImpl(
    GradeAssignmentSubmissionInput input,
  ) => _runGuarded(input.courseId, (capturedUserId) async {
    await remoteDataSource.gradeSubmission(input);
    _assertSession(capturedUserId);
    final cId = input.courseId.trim();
    final aId = input.assignmentId.trim();
    final sId = input.submissionId.trim();
    final subsKey = _submissionsRamKey(capturedUserId, cId, aId);
    final cachedList = _submissionsRamCache[subsKey];
    if (cachedList != null) {
      final patched = cachedList
          .map(
            (item) => item.submissionId == sId
                ? item.copyWith(
                    grade: input.score,
                    gradingStatus: GradingStatus.graded,
                  )
                : item,
          )
          .toList(growable: false);
      _submissionsRamCache[subsKey] =
          List<AssignmentSubmissionListItem>.unmodifiable(patched);
    }
    final detailKey = _detailRamKey(capturedUserId, cId, aId, sId);
    final cachedDetail = _submissionDetailRamCache[detailKey];
    if (cachedDetail != null) {
      _submissionDetailRamCache[detailKey] = cachedDetail.copyWith(
        grade: input.score,
        gradingStatus: GradingStatus.graded,
        gradedAt: DateTime.now().toUtc(),
      );
    }
    securityPurger.notifyCourseGradesInvalidated(cId);
    return unit;
  });

  Future<Either<Failure, Unit>> _publishGradesImpl(
    String courseId,
    String assignmentId,
  ) => _runGuarded(courseId, (capturedUserId) async {
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    try {
      await remoteDataSource.publishGrades(cId, aId);
    } on ServerException catch (e) {
      if (e.errorCode == AssignmentRemoteMapper.alreadyPublishedErrorCode) {
        _assertSession(capturedUserId);
        await _syncPublishedState(cId, aId);
      }
      rethrow;
    }
    _assertSession(capturedUserId);
    await _syncPublishedState(cId, aId);
    securityPurger.notifyCourseGradesInvalidated(cId);
    return unit;
  });

  Future<Either<Failure, PlagiarismReport>> _getPlagiarismReportImpl(
    String courseId,
    String assignmentId,
    String submissionId, {
    bool forceRefresh = false,
  }) {
    final cId = courseId.trim();
    final aId = assignmentId.trim();
    final sId = submissionId.trim();
    final userId = storageService.activeUserId;
    final key = _plagiarismRamKey(userId, cId, aId, sId);
    final cached = _plagiarismReportRamCache[key];
    if (!forceRefresh && userId.isNotEmpty && cached != null) {
      return Future.value(Right(cached));
    }
    return _runGuarded(cId, (capturedUserId) async {
      final model = await remoteDataSource.getPlagiarismReport(cId, aId, sId);
      _assertSession(capturedUserId);
      final entity = model.toEntity();
      _plagiarismReportRamCache[_plagiarismRamKey(
            capturedUserId,
            cId,
            aId,
            sId,
          )] =
          entity;
      return entity;
    });
  }

  Future<Either<Failure, Unit>> _updatePlagiarismStatusImpl(
    UpdatePlagiarismStatusInput input,
  ) => _runGuarded(input.courseId, (capturedUserId) async {
    await remoteDataSource.updatePlagiarismStatus(input);
    _assertSession(capturedUserId);
    final subsKey = _submissionsRamKey(
      capturedUserId,
      input.courseId,
      input.assignmentId,
    );
    final cachedList = _submissionsRamCache[subsKey];
    if (cachedList != null) {
      final patched = cachedList
          .map(
            (item) => item.submissionId == input.submissionId.trim()
                ? item.copyWith(isCheated: input.isCheated)
                : item,
          )
          .toList(growable: false);
      _submissionsRamCache[subsKey] =
          List<AssignmentSubmissionListItem>.unmodifiable(patched);
    }
    final reportKey = _plagiarismRamKey(
      capturedUserId,
      input.courseId,
      input.assignmentId,
      input.submissionId,
    );
    final cachedReport = _plagiarismReportRamCache[reportKey];
    if (cachedReport != null) {
      _plagiarismReportRamCache[reportKey] = cachedReport.copyWith(
        isCheated: input.isCheated,
      );
    }
    final detailKey = _detailRamKey(
      capturedUserId,
      input.courseId,
      input.assignmentId,
      input.submissionId,
    );
    final cachedDetail = _submissionDetailRamCache[detailKey];
    if (cachedDetail != null) {
      _submissionDetailRamCache[detailKey] = cachedDetail.copyWith(
        isCheated: input.isCheated,
      );
    }
    return unit;
  });

  Future<void> _syncPublishedState(String courseId, String assignmentId) async {
    final updated = await localDataSource.markAssignmentPublished(
      courseId,
      assignmentId,
    );
    _emitUpdate(
      courseId,
      _toEntities(updated),
      localDataSource.getCachedMySubmissions(courseId),
    );
  }
}
