import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_attendance.dart';
import '../models/course_attendance_model.dart';

abstract class ICourseAttendanceLocalDataSource {
  CourseAttendanceCacheSnapshot? getCachedAttendanceSync(
    String courseId, {
    bool? isStudentView,
  });

  CourseAttendanceSnapshot? getCachedAttendance(
    String courseId, {
    bool? isStudentView,
  });

  Future<CourseAttendanceSnapshot> saveSnapshot(
    CourseAttendanceSnapshot snapshot, {
    bool markHydrated = false,
  });

  Future<void> purgeCourseAttendance(String courseId);
}

class CourseAttendanceLocalDataSourceImpl
    implements ICourseAttendanceLocalDataSource {
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CourseAttendanceLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.courseAttendanceBox);

  String _hydrationDomain(String courseId, bool isStudentView) =>
      'attendance_${isStudentView ? 'student' : 'instructor'}_${courseId.trim()}';

  @override
  CourseAttendanceCacheSnapshot? getCachedAttendanceSync(
    String courseId, {
    bool? isStudentView,
  }) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    if (!isScopedBoxReadySync(storageService, () => _box)) return null;

    final cached = getCachedAttendance(trimmed, isStudentView: isStudentView);
    if (cached == null) {
      if (isStudentView == null) return null;
      final isHydratedForRole = safeIsBoxHydrated(
        storageService,
        _hydrationDomain(trimmed, isStudentView),
      );
      if (!isHydratedForRole) return null;
      return CourseAttendanceCacheSnapshot(
        snapshot: CourseAttendanceSnapshot(
          courseId: trimmed,
          isStudentView: isStudentView,
        ),
        isHydrated: true,
      );
    }
    final isHydrated = safeIsBoxHydrated(
      storageService,
      _hydrationDomain(trimmed, cached.isStudentView),
    );
    return CourseAttendanceCacheSnapshot(
      snapshot: cached,
      isHydrated: isHydrated,
    );
  }

  @override
  CourseAttendanceSnapshot? getCachedAttendance(
    String courseId, {
    bool? isStudentView,
  }) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    final box = _box;
    if (box == null || !box.isOpen) return null;

    final raw = box.get(trimmed);
    if (raw == null || raw.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final bundle = CourseAttendanceBundleModel.fromLocalJson(
        Map<String, dynamic>.from(decoded),
        fallbackCourseId: trimmed,
      );
      if (bundle == null) return null;
      if (isStudentView != null && bundle.isStudentView != isStudentView) {
        return null;
      }
      return bundle.toEntity();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<CourseAttendanceSnapshot> saveSnapshot(
    CourseAttendanceSnapshot snapshot, {
    bool markHydrated = false,
  }) async {
    final trimmed = snapshot.courseId.trim();
    final normalized = CourseAttendanceSnapshot(
      courseId: trimmed,
      isStudentView: snapshot.isStudentView,
      topics: List<AttendanceTopic>.unmodifiable(snapshot.topics),
      studentRecords: List<StudentAttendanceRecord>.unmodifiable(
        snapshot.studentRecords,
      ),
    );
    final box = _box;
    if (box != null && box.isOpen && trimmed.isNotEmpty) {
      final bundle = CourseAttendanceBundleModel.fromEntity(normalized);
      await box.put(trimmed, jsonEncode(bundle.toLocalJson()));
      if (markHydrated) {
        await storageService.setBoxHydrated(
          _hydrationDomain(trimmed, normalized.isStudentView),
          true,
        );
      }
    }
    return normalized;
  }

  @override
  Future<void> purgeCourseAttendance(String courseId) async {
    await securityPurger.purgeCourseAttendance(courseId);
    await storageService.setBoxHydrated(
      _hydrationDomain(courseId, false),
      false,
    );
    await storageService.setBoxHydrated(
      _hydrationDomain(courseId, true),
      false,
    );
  }
}
