import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_gradebook.dart';
import '../../domain/entities/course_grades_inputs.dart';
import '../../domain/repositories/i_course_grades_repository.dart';
import '../datasources/course_grades_local_data_source.dart';
import '../datasources/course_grades_remote_data_source.dart';

/// Tier-2 (`course_grades_box`) + Tier-3 Security-Locked repository for Course Grades.
class CourseGradesRepositoryImpl implements ICourseGradesRepository {
  final ICourseGradesLocalDataSource localDataSource;
  final ICourseGradesRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  final Set<String> _hydratedScopes = <String>{};
  final Map<String, Future<Either<Failure, CourseGradebookSnapshot>>>
  _inFlightLoads = <String, Future<Either<Failure, CourseGradebookSnapshot>>>{};
  final StreamController<CourseGradebookSnapshot> _updatesController =
      StreamController<CourseGradebookSnapshot>.broadcast();
  final StreamController<String> _courseRemovedController =
      StreamController<String>.broadcast();

  StreamSubscription<String>? _gradesPurgedSub;
  StreamSubscription<String>? _gradesInvalidatedSub;
  StreamSubscription<String>? _coursePurgedSub;

  CourseGradesRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.securityPurger,
  }) {
    _gradesPurgedSub = securityPurger.gradesPurgedEvents.listen(
      _onGradesPurged,
    );
    _gradesInvalidatedSub = securityPurger.gradesInvalidatedEvents.listen(
      _onGradesInvalidated,
    );
    _coursePurgedSub = securityPurger.coursePurgedEvents.listen(
      _onCoursePurged,
    );
  }

  void _onGradesPurged(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
    _emitUpdate(
      CourseGradebookSnapshot(courseId: trimmed, isStudentView: false),
    );
  }

  void _onGradesInvalidated(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    _clearScopesForCourse(trimmed);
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
      (s) => s.contains('::grades::') && s.endsWith('::$courseId'),
    );
    _inFlightLoads.remove('$courseId::true');
    _inFlightLoads.remove('$courseId::false');
  }

  @override
  Stream<CourseGradebookSnapshot> get gradesUpdates =>
      _updatesController.stream;

  @override
  Stream<String> get courseRemovedEvents => _courseRemovedController.stream;

  @override
  CourseGradesCacheSnapshot? getCachedGradebookSync(
    String courseId, {
    bool? isStudentView,
  }) => localDataSource.getCachedGradebookSync(
    courseId,
    isStudentView: isStudentView,
  );

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightLoads.clear();
  }

  String _scopeKey(String userId, String courseId, bool isStudentView) =>
      '$userId::grades::${isStudentView ? 'student' : 'instructor'}::${courseId.trim()}';

  bool _sessionChanged(String capturedUserId) =>
      capturedUserId.isEmpty || storageService.activeUserId != capturedUserId;

  @override
  Future<Either<Failure, CourseGradebookSnapshot>> getCourseGradebook(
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
      final cached = localDataSource.getCachedGradebook(
        trimmedId,
        isStudentView: isStudentView,
      );
      if (cached != null) {
        return Future.value(Right(cached));
      }
    }

    final flightKey = '$trimmedId::$isStudentView';
    if (!forceRefresh && _inFlightLoads.containsKey(flightKey)) {
      return _inFlightLoads[flightKey]!;
    }
    if (forceRefresh && _inFlightLoads.containsKey(flightKey)) {
      _inFlightLoads.remove(flightKey);
    }

    final future = _fetchAndCacheGradebook(
      courseId: trimmedId,
      capturedUserId: capturedUserId,
      isStudentView: isStudentView,
    );
    _inFlightLoads[flightKey] = future;
    return future;
  }

  Future<Either<Failure, CourseGradebookSnapshot>> _fetchAndCacheGradebook({
    required String courseId,
    required String capturedUserId,
    required bool isStudentView,
  }) async {
    try {
      return await _runGuarded(courseId, () async {
        final model = await remoteDataSource.getGradebook(
          courseId,
          isStudentView: isStudentView,
          currentUserId: capturedUserId,
        );
        if (_sessionChanged(capturedUserId)) {
          return const Left(CacheFailure('Session changed mid-flight.'));
        }
        final saved = await localDataSource.saveSnapshot(
          model.toEntity(),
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
  Future<Either<Failure, CourseGradebookSnapshot>> assignStudentGrade(
    AssignStudentGradeInput input,
  ) {
    final courseId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.assignStudentGrade(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current = localDataSource.getCachedGradebook(
        courseId,
        isStudentView: false,
      );
      if (current == null) {
        return _refreshOrEmpty(courseId, capturedUserId);
      }

      final nextStudents = current.students
          .map((student) {
            if (student.studentUserId != input.studentUserId.trim()) {
              return student;
            }
            final nextGrades = Map<String, double>.of(student.grades)
              ..[input.gradeItemId.trim()] = input.score;
            return _recomputeStudentTotals(
              student,
              nextGrades,
              current.gradeItems,
              current.totalMaxPoints,
            );
          })
          .toList(growable: false);

      final saved = await localDataSource.saveSnapshot(
        current.copyWith(
          students: List<StudentGradeRow>.unmodifiable(nextStudents),
        ),
      );
      _emitUpdate(saved);
      return Right(saved);
    });
  }

  @override
  Future<Either<Failure, CourseGradebookSnapshot>> updateTotalPoints(
    UpdateGradeItemTotalPointsInput input,
  ) {
    final courseId = input.courseId.trim();
    final itemId = input.gradeItemId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.updateTotalPoints(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current = localDataSource.getCachedGradebook(
        courseId,
        isStudentView: false,
      );
      if (current == null) {
        return _refreshOrEmpty(courseId, capturedUserId);
      }

      double? oldTotalPoints;
      final nextItems = current.gradeItems
          .map((item) {
            if (item.gradeItemId != itemId) return item;
            oldTotalPoints = item.totalPoints;
            return item.copyWith(totalPoints: input.totalPoints);
          })
          .toList(growable: false);

      final nextTotalMaxPoints = nextItems.fold<double>(
        0.0,
        (sum, item) => sum + item.totalPoints,
      );
      final oldTotal = oldTotalPoints ?? 0.0;
      final shouldRescale = oldTotal > 0 && oldTotal != input.totalPoints;

      final nextStudents = current.students
          .map((student) {
            final nextGrades = Map<String, double>.of(student.grades);
            if (shouldRescale && nextGrades.containsKey(itemId)) {
              final scaled =
                  ((nextGrades[itemId]! * (input.totalPoints / oldTotal)) * 100)
                      .roundToDouble() /
                  100;
              nextGrades[itemId] = scaled;
            }
            return _recomputeStudentTotals(
              student,
              nextGrades,
              nextItems,
              nextTotalMaxPoints,
            );
          })
          .toList(growable: false);

      final saved = await localDataSource.saveSnapshot(
        current.copyWith(
          gradeItems: List<GradeItem>.unmodifiable(nextItems),
          students: List<StudentGradeRow>.unmodifiable(nextStudents),
          totalMaxPoints: nextTotalMaxPoints,
        ),
      );
      _emitUpdate(saved);
      return Right(saved);
    });
  }

  @override
  Future<Either<Failure, CourseGradebookSnapshot>> reorderGradeItems(
    ReorderGradeItemsInput input,
  ) {
    final courseId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.reorderGradeItems(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      final current = localDataSource.getCachedGradebook(
        courseId,
        isStudentView: false,
      );
      if (current == null) {
        return _refreshOrEmpty(courseId, capturedUserId);
      }

      final orderById = <String, int>{
        for (final entry in input.items)
          entry.gradeItemId.trim(): entry.orderIndex,
      };
      final nextItems =
          current.gradeItems
              .map(
                (item) => orderById.containsKey(item.gradeItemId)
                    ? item.copyWith(orderIndex: orderById[item.gradeItemId])
                    : item,
              )
              .toList()
            ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

      final saved = await localDataSource.saveSnapshot(
        current.copyWith(gradeItems: List<GradeItem>.unmodifiable(nextItems)),
      );
      _emitUpdate(saved);
      return Right(saved);
    });
  }

  @override
  Future<Either<Failure, CourseGradebookSnapshot>> importExternalGrades(
    ImportExternalGradesInput input,
  ) {
    final courseId = input.courseId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(courseId, () async {
      await remoteDataSource.importExternalGrades(input);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      _clearScopesForCourse(courseId);
      return getCourseGradebook(
        courseId,
        isStudentView: false,
        forceRefresh: true,
      );
    });
  }

  @override
  Future<Either<Failure, Uint8List>> downloadGradebook(String courseId) {
    final trimmedId = courseId.trim();
    final capturedUserId = storageService.activeUserId;
    return _runGuarded(trimmedId, () async {
      final bytes = await remoteDataSource.downloadGradebook(trimmedId);
      if (_sessionChanged(capturedUserId)) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      return Right(bytes);
    });
  }

  Future<Either<Failure, CourseGradebookSnapshot>> _refreshOrEmpty(
    String courseId,
    String capturedUserId,
  ) async {
    if (_sessionChanged(capturedUserId)) {
      return const Left(CacheFailure('Session changed mid-flight.'));
    }
    return getCourseGradebook(
      courseId,
      isStudentView: false,
      forceRefresh: true,
    );
  }

  StudentGradeRow _recomputeStudentTotals(
    StudentGradeRow student,
    Map<String, double> nextGrades,
    List<GradeItem> items,
    double totalMaxPoints,
  ) {
    var totalScore = 0.0;
    for (final item in items) {
      totalScore += nextGrades[item.gradeItemId] ?? 0.0;
    }
    totalScore = (totalScore * 100).roundToDouble() / 100;
    final totalPct = totalMaxPoints > 0
        ? ((totalScore / totalMaxPoints * 100) * 100).roundToDouble() / 100
        : 0.0;
    return student.copyWith(
      grades: Map<String, double>.unmodifiable(nextGrades),
      totalScore: totalScore,
      totalPercentage: totalPct,
    );
  }

  void _emitUpdate(CourseGradebookSnapshot snapshot) {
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
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }

  void dispose() {
    _gradesPurgedSub?.cancel();
    _gradesInvalidatedSub?.cancel();
    _coursePurgedSub?.cancel();
    _updatesController.close();
    _courseRemovedController.close();
  }
}
