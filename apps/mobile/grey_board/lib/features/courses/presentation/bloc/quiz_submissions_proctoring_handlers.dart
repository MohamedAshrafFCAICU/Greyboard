part of 'quiz_submissions_bloc.dart';

extension _QuizSubmissionsProctoringHandlers on QuizSubmissionsBloc {
  Future<void> _handleCheatingReportRequested(
    QuizCheatingReportRequested event,
    Emitter<QuizSubmissionsState> emit,
  ) async {
    final seq = ++_reportSeq;
    final cachedReport = quizzesRepository.getCachedCheatingReportSync(
      courseId,
      quizId,
      event.submissionId,
    );
    if (cachedReport != null) {
      final cachedCaptures = quizzesRepository.getCachedViolationCapturesSync(
        courseId,
        quizId,
        event.submissionId,
      );
      emit(
        state.clearedFeedback().copyWith(
          isLoadingReport: false,
          reportNotReady: false,
          cheatingReport: FieldUpdate<CheatingDetectionReport?>(cachedReport),
          reportError: const FieldUpdate<String?>(null),
          violationCaptures: cachedCaptures ?? const <ViolationCaptureItem>[],
          isLoadingCaptures: cachedCaptures == null,
        ),
      );
      if (cachedCaptures == null) {
        await _loadViolationCaptures(event.submissionId, seq, emit);
      } else {
        await _loadMissingCaptureBytes(cachedCaptures, seq, emit);
      }
      return;
    }

    emit(
      state.clearedFeedback().copyWith(
        isLoadingReport: true,
        reportNotReady: false,
        cheatingReport: const FieldUpdate<CheatingDetectionReport?>(null),
        reportError: const FieldUpdate<String?>(null),
        violationCaptures: const <ViolationCaptureItem>[],
        isLoadingCaptures: false,
        captureBytesByFileName: const <String, Uint8List>{},
        loadingCaptureFiles: const <String>{},
        failedCaptureFiles: const <String>{},
      ),
    );

    final result = await getCheatingDetectionReportUseCase(
      courseId,
      quizId,
      event.submissionId,
    );
    if (seq != _reportSeq) return;

    CheatingDetectionReport? loadedReport;
    var failed = false;
    result.fold(
      (failure) {
        failed = true;
        if (failure is CourseAccessRevokedFailure) {
          emit(state.copyWith(isLoadingReport: false));
          _emitRevoked(emit, failure.message);
          return;
        }
        final code = _extractErrorCode(failure);
        final notReady =
            code ==
            CourseQuizzesRemoteDataSourceImpl.cheatingReportNotReadyErrorCode;
        emit(
          state.copyWith(
            isLoadingReport: false,
            reportNotReady: notReady,
            cheatingReport: const FieldUpdate<CheatingDetectionReport?>(null),
            reportError: FieldUpdate<String?>(
              notReady ? null : failure.message,
            ),
          ),
        );
      },
      (report) {
        loadedReport = report;
      },
    );

    if (failed || loadedReport == null || seq != _reportSeq) return;

    emit(
      state.copyWith(
        isLoadingReport: false,
        reportNotReady: false,
        cheatingReport: FieldUpdate<CheatingDetectionReport?>(loadedReport),
        isLoadingCaptures: true,
      ),
    );

    await _loadViolationCaptures(event.submissionId, seq, emit);
  }

  Future<void> _loadViolationCaptures(
    String submissionId,
    int seq,
    Emitter<QuizSubmissionsState> emit,
  ) async {
    final capturesRes = await getViolationCapturesUseCase(
      courseId,
      quizId,
      submissionId,
    );
    if (seq != _reportSeq) return;

    List<ViolationCaptureItem> captures = const <ViolationCaptureItem>[];
    capturesRes.fold(
      (failure) {
        if (failure is CourseAccessRevokedFailure) {
          emit(state.copyWith(isLoadingCaptures: false));
          _emitRevoked(emit, failure.message);
          return;
        }
        emit(
          state.copyWith(
            isLoadingCaptures: false,
            violationCaptures: const <ViolationCaptureItem>[],
          ),
        );
      },
      (items) {
        captures = items;
        emit(
          state.copyWith(isLoadingCaptures: false, violationCaptures: items),
        );
      },
    );

    if (captures.isEmpty || seq != _reportSeq) return;
    await _loadMissingCaptureBytes(captures, seq, emit);
  }

  Future<void> _loadMissingCaptureBytes(
    List<ViolationCaptureItem> captures,
    int seq,
    Emitter<QuizSubmissionsState> emit,
  ) async {
    for (final cap in captures) {
      if (seq != _reportSeq) return;
      final fileName = cap.fileName.trim();
      if (fileName.isEmpty ||
          state.captureBytesByFileName.containsKey(fileName)) {
        continue;
      }
      final nextLoading = Set<String>.of(state.loadingCaptureFiles)
        ..add(fileName);
      final nextFailed = Set<String>.of(state.failedCaptureFiles)
        ..remove(fileName);
      emit(
        state.copyWith(
          loadingCaptureFiles: nextLoading,
          failedCaptureFiles: nextFailed,
        ),
      );

      final bytesRes = await getViolationCaptureBytesUseCase(
        courseId,
        quizId,
        fileName,
      );
      if (seq != _reportSeq) return;

      final afterLoading = Set<String>.of(state.loadingCaptureFiles)
        ..remove(fileName);
      bytesRes.fold(
        (failure) {
          if (failure is CourseAccessRevokedFailure) {
            emit(state.copyWith(loadingCaptureFiles: afterLoading));
            _emitRevoked(emit, failure.message);
            return;
          }
          final afterFailed = Set<String>.of(state.failedCaptureFiles)
            ..add(fileName);
          emit(
            state.copyWith(
              loadingCaptureFiles: afterLoading,
              failedCaptureFiles: afterFailed,
            ),
          );
        },
        (bytes) {
          final nextMap = Map<String, Uint8List>.of(
            state.captureBytesByFileName,
          )..[fileName] = bytes;
          emit(
            state.copyWith(
              loadingCaptureFiles: afterLoading,
              captureBytesByFileName: Map<String, Uint8List>.unmodifiable(
                nextMap,
              ),
            ),
          );
        },
      );
    }
  }
}
