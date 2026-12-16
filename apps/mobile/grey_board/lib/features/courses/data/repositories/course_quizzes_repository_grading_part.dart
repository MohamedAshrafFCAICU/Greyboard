part of 'course_quizzes_repository_impl.dart';

extension _CourseQuizzesRepositoryGradingExt on CourseQuizzesRepositoryImpl {
  String _submissionsRamKey(String userId, String courseId, String quizId) =>
      '$userId::quiz_subs::${courseId.trim()}::${quizId.trim()}';

  String _submissionDetailRamKey(
    String userId,
    String courseId,
    String quizId,
    String submissionId,
  ) =>
      '$userId::quiz_sub_detail::${courseId.trim()}::${quizId.trim()}::${submissionId.trim()}';

  String _cheatingReportRamKey(
    String userId,
    String courseId,
    String quizId,
    String submissionId,
  ) =>
      '$userId::quiz_report::${courseId.trim()}::${quizId.trim()}::${submissionId.trim()}';

  String _violationCapturesRamKey(
    String userId,
    String courseId,
    String quizId,
    String submissionId,
  ) =>
      '$userId::quiz_captures::${courseId.trim()}::${quizId.trim()}::${submissionId.trim()}';

  String _captureBytesRamKey(
    String userId,
    String courseId,
    String quizId,
    String fileName,
  ) =>
      '$userId::quiz_capture_bytes::${courseId.trim()}::${quizId.trim()}::${fileName.trim()}';

  List<QuizSubmissionListItem>? _getCachedQuizSubmissionsSyncImpl(
    String courseId,
    String quizId,
  ) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final qId = quizId.trim();
    if (userId.isEmpty || cId.isEmpty || qId.isEmpty) return null;
    return _quizSubmissionsRamCache[_submissionsRamKey(userId, cId, qId)];
  }

  QuizSubmissionDetail? _getCachedQuizSubmissionDetailSyncImpl(
    String courseId,
    String quizId,
    String submissionId,
  ) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final qId = quizId.trim();
    final sId = submissionId.trim();
    if (userId.isEmpty || cId.isEmpty || qId.isEmpty || sId.isEmpty) {
      return null;
    }
    return _quizSubmissionDetailRamCache[_submissionDetailRamKey(
      userId,
      cId,
      qId,
      sId,
    )];
  }

  CheatingDetectionReport? _getCachedCheatingReportSyncImpl(
    String courseId,
    String quizId,
    String submissionId,
  ) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final qId = quizId.trim();
    final sId = submissionId.trim();
    if (userId.isEmpty || cId.isEmpty || qId.isEmpty || sId.isEmpty) {
      return null;
    }
    return _cheatingReportRamCache[_cheatingReportRamKey(
      userId,
      cId,
      qId,
      sId,
    )];
  }

  List<ViolationCaptureItem>? _getCachedViolationCapturesSyncImpl(
    String courseId,
    String quizId,
    String submissionId,
  ) {
    final userId = storageService.activeUserId;
    final cId = courseId.trim();
    final qId = quizId.trim();
    final sId = submissionId.trim();
    if (userId.isEmpty || cId.isEmpty || qId.isEmpty || sId.isEmpty) {
      return null;
    }
    return _violationCapturesRamCache[_violationCapturesRamKey(
      userId,
      cId,
      qId,
      sId,
    )];
  }

  void _clearProctoringSessionCachesImpl(String courseId, String quizId) {
    final cId = courseId.trim();
    final qId = quizId.trim();
    if (cId.isEmpty || qId.isEmpty) return;
    _cheatingReportRamCache.removeWhere(
      (k, _) => k.contains('::quiz_report::$cId::$qId::'),
    );
    _violationCapturesRamCache.removeWhere(
      (k, _) => k.contains('::quiz_captures::$cId::$qId::'),
    );
    _violationCaptureBytesRamCache.removeWhere(
      (k, _) => k.contains('::quiz_capture_bytes::$cId::$qId::'),
    );
  }

  Future<Either<Failure, List<QuizSubmissionListItem>>> _getQuizSubmissionsImpl(
    String courseId,
    String quizId, {
    bool forceRefresh = false,
  }) => _runGuarded(courseId, (capturedUserId) async {
    final cId = courseId.trim();
    final qId = quizId.trim();
    if (forceRefresh) {
      _quizSubmissionDetailRamCache.removeWhere(
        (k, _) => k.contains('::quiz_sub_detail::$cId::$qId::'),
      );
      _clearProctoringSessionCachesImpl(cId, qId);
    }
    final models = await remoteDataSource.getQuizSubmissions(cId, qId);
    _assertSession(capturedUserId);
    final list = List<QuizSubmissionListItem>.unmodifiable(
      models.map((m) => m.toEntity()),
    );
    _quizSubmissionsRamCache[_submissionsRamKey(capturedUserId, cId, qId)] =
        list;
    return list;
  });

  Future<Either<Failure, QuizSubmissionDetail>> _getQuizSubmissionDetailImpl(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) {
    final cId = courseId.trim();
    final qId = quizId.trim();
    final sId = submissionId.trim();
    final userId = storageService.activeUserId;
    final key = _submissionDetailRamKey(userId, cId, qId, sId);
    final cached = _quizSubmissionDetailRamCache[key];
    if (!forceRefresh && userId.isNotEmpty && cached != null) {
      return Future.value(Right(cached));
    }
    return _runGuarded(cId, (capturedUserId) async {
      final model = await remoteDataSource.getQuizSubmissionDetail(
        cId,
        qId,
        sId,
      );
      _assertSession(capturedUserId);
      final entity = model.toEntity();
      _quizSubmissionDetailRamCache[_submissionDetailRamKey(
            capturedUserId,
            cId,
            qId,
            sId,
          )] =
          entity;
      return entity;
    });
  }

  Future<Either<Failure, Unit>> _gradeQuestionAnswerImpl(
    GradeQuizQuestionAnswerInput input,
  ) => _runGuarded(input.courseId, (capturedUserId) async {
    await remoteDataSource.gradeQuestionAnswer(input);
    _assertSession(capturedUserId);
    final cId = input.courseId.trim();
    final qId = input.quizId.trim();
    final sId = input.submissionId.trim();
    final aId = input.answerId.trim();

    final detailKey = _submissionDetailRamKey(capturedUserId, cId, qId, sId);
    final cachedDetail = _quizSubmissionDetailRamCache[detailKey];
    var promotedToGraded = false;
    if (cachedDetail != null) {
      final nextQuestions = cachedDetail.questions
          .map((q) {
            final ans = q.studentAnswer;
            if (ans == null || ans.answerId != aId) return q;
            final nextAns = ans.copyWith(
              score: FieldUpdate<double?>(input.score),
              isCorrect: FieldUpdate<bool?>(input.score >= q.points),
            );
            return q.copyWith(
              studentAnswer: FieldUpdate<QuizSubmissionAnswer?>(nextAns),
              score: FieldUpdate<double?>(input.score),
            );
          })
          .toList(growable: false);

      final nextTotal = nextQuestions.fold<double>(
        0.0,
        (sum, q) => sum + (q.score ?? q.studentAnswer?.score ?? 0.0),
      );
      final allAnsweredGraded = nextQuestions
          .where((q) => q.studentAnswer != null)
          .every((q) => (q.score ?? q.studentAnswer?.score) != null);
      final nextStatus = allAnsweredGraded
          ? GradingStatus.graded
          : cachedDetail.gradingStatus;
      promotedToGraded = nextStatus == GradingStatus.graded;

      _quizSubmissionDetailRamCache[detailKey] = cachedDetail.copyWith(
        totalScore: FieldUpdate<double?>(nextTotal),
        gradingStatus: nextStatus,
        questions: List<QuizSubmissionQuestion>.unmodifiable(nextQuestions),
      );
    }

    if (promotedToGraded) {
      _patchSubmissionStatusInRam(capturedUserId, cId, qId, sId);
    }
    securityPurger.notifyCourseGradesInvalidated(cId);
    return unit;
  });

  Future<Either<Failure, Unit>> _gradeQuizSubmissionImpl(
    GradeQuizSubmissionInput input,
  ) => _runGuarded(input.courseId, (capturedUserId) async {
    await remoteDataSource.gradeQuizSubmission(input);
    _assertSession(capturedUserId);
    final cId = input.courseId.trim();
    final qId = input.quizId.trim();
    final sId = input.submissionId.trim();

    _patchSubmissionStatusInRam(capturedUserId, cId, qId, sId);

    final detailKey = _submissionDetailRamKey(capturedUserId, cId, qId, sId);
    final cachedDetail = _quizSubmissionDetailRamCache[detailKey];
    if (cachedDetail != null) {
      _quizSubmissionDetailRamCache[detailKey] = cachedDetail.copyWith(
        totalScore: FieldUpdate<double?>(input.score),
        gradingStatus: GradingStatus.graded,
      );
    }
    securityPurger.notifyCourseGradesInvalidated(cId);
    return unit;
  });

  void _patchSubmissionStatusInRam(
    String userId,
    String courseId,
    String quizId,
    String submissionId,
  ) {
    final subsKey = _submissionsRamKey(userId, courseId, quizId);
    final cachedList = _quizSubmissionsRamCache[subsKey];
    if (cachedList == null) return;
    final patched = cachedList
        .map(
          (item) => item.submissionId == submissionId
              ? item.copyWith(gradingStatus: GradingStatus.graded)
              : item,
        )
        .toList(growable: false);
    _quizSubmissionsRamCache[subsKey] =
        List<QuizSubmissionListItem>.unmodifiable(patched);
  }

  Future<Either<Failure, Unit>> _publishQuizGradesImpl(
    String courseId,
    String quizId,
  ) => _runGuarded(courseId, (capturedUserId) async {
    final cId = courseId.trim();
    final qId = quizId.trim();
    try {
      await remoteDataSource.publishQuizGrades(cId, qId);
    } on ServerException catch (e) {
      if (e.errorCode == QuizRemoteMapper.alreadyPublishedErrorCode) {
        _assertSession(capturedUserId);
        await _syncPublishedState(cId, qId);
      }
      rethrow;
    }
    _assertSession(capturedUserId);
    await _syncPublishedState(cId, qId);
    securityPurger.notifyCourseGradesInvalidated(cId);
    return unit;
  });

  Future<void> _syncPublishedState(String courseId, String quizId) async {
    final updated = await localDataSource.markQuizPublished(courseId, quizId);
    _emitUpdate(courseId, _toEntities(updated));
  }

  Future<Either<Failure, CheatingDetectionReport>>
  _getCheatingDetectionReportImpl(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) {
    final cId = courseId.trim();
    final qId = quizId.trim();
    final sId = submissionId.trim();
    final userId = storageService.activeUserId;
    final key = _cheatingReportRamKey(userId, cId, qId, sId);
    final cached = _cheatingReportRamCache[key];
    if (!forceRefresh && userId.isNotEmpty && cached != null) {
      return Future.value(Right(cached));
    }
    return _runGuarded(cId, (capturedUserId) async {
      final model = await remoteDataSource.getCheatingDetectionReport(
        cId,
        qId,
        sId,
      );
      _assertSession(capturedUserId);
      final entity = model.toEntity();
      // Strictly cache 200 OK reports only — never 404.
      _cheatingReportRamCache[_cheatingReportRamKey(
            capturedUserId,
            cId,
            qId,
            sId,
          )] =
          entity;
      return entity;
    });
  }

  Future<Either<Failure, List<ViolationCaptureItem>>> _getViolationCapturesImpl(
    String courseId,
    String quizId,
    String submissionId, {
    bool forceRefresh = false,
  }) {
    final cId = courseId.trim();
    final qId = quizId.trim();
    final sId = submissionId.trim();
    final userId = storageService.activeUserId;
    final key = _violationCapturesRamKey(userId, cId, qId, sId);
    final cached = _violationCapturesRamCache[key];
    if (!forceRefresh && userId.isNotEmpty && cached != null) {
      return Future.value(Right(cached));
    }
    return _runGuarded(cId, (capturedUserId) async {
      final models = await remoteDataSource.getViolationCaptures(cId, qId, sId);
      _assertSession(capturedUserId);
      final list = List<ViolationCaptureItem>.unmodifiable(
        models.map((m) => m.toEntity()),
      );
      _violationCapturesRamCache[_violationCapturesRamKey(
            capturedUserId,
            cId,
            qId,
            sId,
          )] =
          list;
      return list;
    });
  }

  Future<Either<Failure, Uint8List>> _getViolationCaptureBytesImpl(
    String courseId,
    String quizId,
    String fileName,
  ) {
    final cId = courseId.trim();
    final qId = quizId.trim();
    final fName = fileName.trim();
    final userId = storageService.activeUserId;
    final key = _captureBytesRamKey(userId, cId, qId, fName);
    final cached = _violationCaptureBytesRamCache[key];
    if (userId.isNotEmpty && cached != null) {
      return Future.value(Right(cached));
    }
    return _runGuarded(cId, (capturedUserId) async {
      final bytes = await remoteDataSource.getViolationCaptureBytes(
        cId,
        qId,
        fName,
      );
      _assertSession(capturedUserId);
      _violationCaptureBytesRamCache[_captureBytesRamKey(
            capturedUserId,
            cId,
            qId,
            fName,
          )] =
          bytes;
      return bytes;
    });
  }
}
