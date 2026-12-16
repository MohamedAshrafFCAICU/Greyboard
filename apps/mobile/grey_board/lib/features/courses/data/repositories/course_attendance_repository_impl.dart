import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_attendance.dart';
import '../../domain/entities/course_attendance_inputs.dart';
import '../../domain/repositories/i_course_attendance_repository.dart';
import '../datasources/course_attendance_local_data_source.dart';
import '../datasources/course_attendance_remote_data_source.dart';

/// Tier-1 (QR payloads memory-only) + Tier-2 (encrypted `course_attendance_box`
/// history) + Tier-3 Security-Locked repository for Course Attendance.
class CourseAttendanceRepositoryImpl implements ICourseAttendanceRepository {
  final ICourseAttendanceLocalDataSource localDataSource;
  final ICourseAttendanceRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, CourseAttendanceSnapshot>>>
  _inFlightLoads =
      <String, Future<Either<Failure, CourseAttendanceSnapshot>>>{};
  final StreamController<CourseAttendanceSnapshot> _updatesController =
      StreamController<CourseAttendanceSnapshot>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _attendancePurgedSub;
  StreamSubscription<String>? _coursePurgedSub;

  CourseAttendanceRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.securityPurger,
  }) {
    _attendancePurgedSub = securityPurger.attendancePurgedEvents.listen(
      _onAttendancePurged,
    );
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCoursePurged,
    );
  }

  void _onAttendancePurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
    _emitUpdate(
      CourseAttendanceSnapshot(courseId: trimmed, isStudentView: false),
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
      (s) => s.contains('::attendance::') && s.endsWith('::$courseId'),
    );
    _inFlightLoads.remove('$courseId::true');
    _inFlightLoads.remove('$courseId::false');
  }

  @override
  Stream<CourseAttendanceSnapshot> get attendanceUpdates =>
      _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  CourseAttendanceCacheSnapshot? getCachedAttendanceSync(
    String courseId, {
    bool? isStudentView,
  }) => localDataSource.getCachedAttendanceSync(
    courseId,
    isStudentView: isStudentView,
  );

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightLoads.clear();
  }

  String _scopeKey(String userId, String courseId, bool isStudentView) =>
      '$userId::attendance::${isStudentView ? 'student' : 'instructor'}::${courseId.trim()}';

  bool _sessionChanged(String capturedUserId) =>
      capturedUserId.isEmpty || storageService.activeUserId != capturedUserId;

  @override
  Future<Either<Failure, CourseAttendanceSnapshot>> getCourseAttendance(
    String courseId, {
    required bool isStudentView,
    bool forceRefresh = false,
  }) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    final scope = _scopeKey(capturedUserId, trimmedId, isStudentView);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedAttendance(
        trimmedId,
        isStudentView: isStudentView,
      );
      if (cached != null) {
        return Future.value(Right(cached));
      }
    }

    final flightKey = '$trimmedId::$isStudentView';
    if (_inFlightLoads.containsKey(flightKey)) {
      return _inFlightLoads[flightKey]!;
    }

    final future = _fetchAndCacheAttendance(
      courseId: trimmedId,
      capturedUserId: capturedUserId,
      isStudentView: isStudentView,
    );
    _inFlightLoads[flightKey] = future;
    return future;
  }

  Future<Either<Failure, CourseAttendanceSnapshot>> _fetchAndCacheAttendance({
    required String courseId,
    required String capturedUserId,
    required bool isStudentView,
  }) async {
    try {
      return await _runGuarded(courseId, () async {
        final CourseAttendanceSnapshot snapshot;
        if (isStudentView) {
          final records = await remoteDataSource.getStudentPublishedAttendance(
            courseId,
            currentUserId: capturedUserId,
          );
          if (_sessionChanged(capturedUserId)) {
            return const Left(CacheFailure('Session changed mid-flight.'));
          }
          snapshot = CourseAttendanceSnapshot(
            courseId: courseId,
            isStudentView: true,
            studentRecords: List<StudentAttendanceRecord>.unmodifiable(
              records.map((m) => m.toEntity()),
            ),
          );
        } else {
          final topics = await remoteDataSource.getAllAttendances(courseId);
          if (_sessionChanged(capturedUserId)) {
            return const Left(CacheFailure('Session changed mid-flight.'));
          }
          snapshot = CourseAttendanceSnapshot(
            courseId: courseId,
            isStudentView: false,
            topics: List<AttendanceTopic>.unmodifiable(
              topics.map((m) => m.toEntity()),
            ),
          );
        }

        final saved = await localDataSource.saveSnapshot(
          snapshot,
          markHydrated: true,
        );
        _hydratedScopes.add(_scopeKey(capturedUserId, courseId, isStudentView));
        _emitUpdate(saved);
        return Right(saved);
      });
    } finally {
      _inFlightLoads.remove('$courseId::$isStudentView');
    }
  }

  @override
  Future<
    Either<
      Failure,
      ({GeneratedAttendanceQr qr, CourseAttendanceSnapshot snapshot})
    >
  >
  generateQrCode(GenerateAttendanceQrInput input) {
    final courseId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      final qrModel = await remoteDataSource.generateQrCode(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      final qr = qrModel.toEntity();
      final current =
          localDataSource.getCachedAttendance(courseId, isStudentView: false) ??
          CourseAttendanceSnapshot(courseId: courseId, isStudentView: false);

      final alreadyExists = current.topics.any((t) => t.id == qr.attendanceId);
      final List<AttendanceTopic> nextTopics;
      if (alreadyExists) {
        nextTopics = current.topics;
      } else {
        final newTopic = AttendanceTopic(
          id: qr.attendanceId,
          topicName: qr.topicName,
          totalNumberOfAttendedStudents: 0,
          totalPoints: input.points ?? 0.0,
        );
        nextTopics = List<AttendanceTopic>.unmodifiable([
          newTopic,
          ...current.topics,
        ]);
      }

      final saved = await localDataSource.saveSnapshot(
        current.copyWith(topics: nextTopics),
        markHydrated: true,
      );
      _hydratedScopes.add(_scopeKey(capturedUserId, courseId, false));
      _emitUpdate(saved);
      return Right((qr: qr, snapshot: saved));
    });
  }

  @override
  Future<Either<Failure, CourseAttendanceSnapshot>> addStudentManually(
    AddStudentAttendanceInput input,
  ) {
    final courseId = input.courseId.trim();
    final attendanceId = input.attendanceId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.addStudentManually(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final scans = await remoteDataSource.getScansByAttendanceId(
        courseId,
        attendanceId,
      );
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current = localDataSource.getCachedAttendance(
        courseId,
        isStudentView: false,
      );
      if (current == null || !current.topics.any((t) => t.id == attendanceId)) {
        final fullTopics = await remoteDataSource.getAllAttendances(courseId);
        if (_sessionChanged(capturedUserId)) {
          return const Left(CacheFailure('Session changed mid-flight.'));
        }
        final saved = await localDataSource.saveSnapshot(
          CourseAttendanceSnapshot(
            courseId: courseId,
            isStudentView: false,
            topics: List<AttendanceTopic>.unmodifiable(
              fullTopics.map((m) => m.toEntity()),
            ),
          ),
          markHydrated: true,
        );
        _emitUpdate(saved);
        return Right(saved);
      }

      final scanEntities = List<AttendanceScan>.unmodifiable(
        scans.map((m) => m.toEntity()),
      );
      final nextTopics = current.topics
          .map(
            (t) => t.id == attendanceId
                ? t.copyWith(
                    scans: scanEntities,
                    totalNumberOfAttendedStudents: scanEntities.length,
                  )
                : t,
          )
          .toList(growable: false);

      final saved = await localDataSource.saveSnapshot(
        current.copyWith(
          topics: List<AttendanceTopic>.unmodifiable(nextTopics),
        ),
      );
      _emitUpdate(saved);
      securityPurger.notifyCourseGradesInvalidated(courseId);
      return Right(saved);
    });
  }

  @override
  Future<Either<Failure, CourseAttendanceSnapshot>> removeScan(
    RemoveAttendanceScanInput input,
  ) {
    final courseId = input.courseId.trim();
    final attendanceId = input.attendanceId.trim();
    final scanId = input.scanId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.removeScan(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current =
          localDataSource.getCachedAttendance(courseId, isStudentView: false) ??
          CourseAttendanceSnapshot(courseId: courseId, isStudentView: false);

      final nextTopics = current.topics
          .map((t) {
            if (t.id != attendanceId) return t;
            final nextScans = t.scans
                .where((s) => s.scanId != scanId)
                .toList(growable: false);
            return t.copyWith(
              scans: List<AttendanceScan>.unmodifiable(nextScans),
              totalNumberOfAttendedStudents: nextScans.length,
            );
          })
          .toList(growable: false);

      final saved = await localDataSource.saveSnapshot(
        current.copyWith(
          topics: List<AttendanceTopic>.unmodifiable(nextTopics),
        ),
      );
      _emitUpdate(saved);
      securityPurger.notifyCourseGradesInvalidated(courseId);
      return Right(saved);
    });
  }

  @override
  Future<Either<Failure, CourseAttendanceSnapshot>> deleteTopic(
    DeleteAttendanceTopicInput input,
  ) {
    final courseId = input.courseId.trim();
    final attendanceId = input.attendanceId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.deleteTopic(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current =
          localDataSource.getCachedAttendance(courseId, isStudentView: false) ??
          CourseAttendanceSnapshot(courseId: courseId, isStudentView: false);

      final nextTopics = current.topics
          .where((t) => t.id != attendanceId)
          .toList(growable: false);
      final saved = await localDataSource.saveSnapshot(
        current.copyWith(
          topics: List<AttendanceTopic>.unmodifiable(nextTopics),
        ),
      );
      _emitUpdate(saved);
      securityPurger.notifyCourseGradesInvalidated(courseId);
      return Right(saved);
    });
  }

  @override
  Future<Either<Failure, Unit>> publishGrades(
    PublishAttendanceGradesInput input,
  ) {
    final courseId = input.courseId.trim();
    final attendanceId = input.attendanceId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      try {
        await remoteDataSource.publishGrades(input);
      } on ServerException catch (e) {
        if (e.errorCode ==
                CourseAttendanceRemoteDataSourceImpl.alreadyPublishedCode &&
            !_sessionChanged(capturedUserId)) {
          await _markTopicPublishedInCache(courseId, attendanceId);
        }
        rethrow;
      }
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      await _markTopicPublishedInCache(courseId, attendanceId);
      securityPurger.notifyCourseGradesInvalidated(courseId);
      return const Right(unit);
    });
  }

  Future<void> _markTopicPublishedInCache(
    String courseId,
    String attendanceId,
  ) async {
    final current = localDataSource.getCachedAttendance(
      courseId,
      isStudentView: false,
    );
    if (current == null) return;
    final hasMatch = current.topics.any(
      (t) => t.id == attendanceId && !t.isPublished,
    );
    if (!hasMatch) return;
    final nextTopics = current.topics
        .map((t) => t.id == attendanceId ? t.copyWith(isPublished: true) : t)
        .toList(growable: false);
    final saved = await localDataSource.saveSnapshot(
      current.copyWith(topics: List<AttendanceTopic>.unmodifiable(nextTopics)),
    );
    _emitUpdate(saved);
  }

  @override
  Future<Either<Failure, Unit>> scanCode(ScanAttendanceCodeInput input) {
    final courseId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.scanCode(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      unawaited(
        getCourseAttendance(courseId, isStudentView: true, forceRefresh: true),
      );
      return const Right(unit);
    });
  }

  void _emitUpdate(CourseAttendanceSnapshot snapshot) {
    if (!_updatesController.isClosed) {
      _updatesController.add(snapshot);
    }
  }

  Future<Either<Failure, T>> _runGuarded<T>(
    String courseId,
    Future<Either<Failure, T>> Function() action,
  ) async {
    try {
      return await action();
    } on CourseAccessRevokedException catch (e) {
      _clearScopesForCourse(courseId);
      await securityPurger.purgeCourse(courseId);
      return Left(CourseAccessRevokedFailure(e.message));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Failure _mapServerException(ServerException e) {
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 401) return AuthFailure(e.message);
    if (e.statusCode == 404) {
      return ServerFailure(e.message, e.errorCode, e.statusCode);
    }
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }

  void dispose() {
    _attendancePurgedSub?.cancel();
    _coursePurgedSub?.cancel();
    _updatesController.close();
    _courseRemovedController.close();
  }
}
