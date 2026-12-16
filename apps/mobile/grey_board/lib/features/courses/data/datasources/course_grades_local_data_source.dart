import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_gradebook.dart';
import '../models/course_gradebook_model.dart';

abstract class ICourseGradesLocalDataSource {
  CourseGradesCacheSnapshot? getCachedGradebookSync(
    String courseId, {
    bool? isStudentView,
  });

  CourseGradebookSnapshot? getCachedGradebook(
    String courseId, {
    bool? isStudentView,
  });

  Future<CourseGradebookSnapshot> saveSnapshot(
    CourseGradebookSnapshot snapshot, {
    bool markHydrated = false,
  });

  Future<void> purgeCourseGrades(String courseId);
}

class CourseGradesLocalDataSourceImpl implements ICourseGradesLocalDataSource {
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CourseGradesLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.courseGradesBox);

  String _hydrationDomain(String courseId, bool isStudentView) =>
      'grades_${isStudentView ? 'student' : 'instructor'}_${courseId.trim()}';

  @override
  CourseGradesCacheSnapshot? getCachedGradebookSync(
    String courseId, {
    bool? isStudentView,
  }) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    if (!isScopedBoxReadySync(storageService, () => _box)) return null;

    final cached = getCachedGradebook(trimmed, isStudentView: isStudentView);
    if (cached == null) {
      if (isStudentView == null) return null;
      final isHydratedForRole = safeIsBoxHydrated(
        storageService,
        _hydrationDomain(trimmed, isStudentView),
      );
      if (!isHydratedForRole) return null;
      return CourseGradesCacheSnapshot(
        snapshot: CourseGradebookSnapshot(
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
    return CourseGradesCacheSnapshot(snapshot: cached, isHydrated: isHydrated);
  }

  @override
  CourseGradebookSnapshot? getCachedGradebook(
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
      final bundle = CourseGradebookBundleModel.fromLocalJson(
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
  Future<CourseGradebookSnapshot> saveSnapshot(
    CourseGradebookSnapshot snapshot, {
    bool markHydrated = false,
  }) async {
    final trimmed = snapshot.courseId.trim();
    final sortedItems = List<GradeItem>.of(snapshot.gradeItems)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final normalized = CourseGradebookSnapshot(
      courseId: trimmed,
      isStudentView: snapshot.isStudentView,
      gradeItems: List<GradeItem>.unmodifiable(sortedItems),
      students: List<StudentGradeRow>.unmodifiable(snapshot.students),
      totalMaxPoints: snapshot.totalMaxPoints,
    );
    final box = _box;
    if (box != null && box.isOpen && trimmed.isNotEmpty) {
      final bundle = CourseGradebookBundleModel.fromEntity(normalized);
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
  Future<void> purgeCourseGrades(String courseId) async {
    await securityPurger.purgeCourseGrades(courseId);
    final trimmed = courseId.trim();
    await storageService.setBoxHydrated(
      _hydrationDomain(trimmed, false),
      false,
    );
    await storageService.setBoxHydrated(_hydrationDomain(trimmed, true), false);
  }
}
