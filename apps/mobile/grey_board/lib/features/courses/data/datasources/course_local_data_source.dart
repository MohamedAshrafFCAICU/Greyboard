import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_cache_snapshot.dart';
import '../../domain/entities/course_summary.dart';
import '../models/course_summary_model.dart';

abstract class ICourseLocalDataSource {
  CourseCacheSnapshot? getCachedEnrolledSync();

  CourseCacheSnapshot? getCachedArchivedSync();

  List<CourseSummaryModel> getCachedEnrolled();

  List<CourseSummaryModel> getCachedArchived();

  Future<void> replaceEnrolledCourses(List<CourseSummaryModel> models);

  Future<void> replaceArchivedCourses(List<CourseSummaryModel> models);

  Future<void> purgeCourse(String courseId);
}

class CourseLocalDataSourceImpl implements ICourseLocalDataSource {
  static const String enrolledHydrationDomain = 'courses_enrolled';
  static const String archivedHydrationDomain = 'courses_archived';

  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CourseLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _enrolledBox =>
      storageService.getUserBox(StorageKeys.coursesBox);

  Box<String>? get _archivedBox =>
      storageService.getUserBox(StorageKeys.archivedCoursesBox);

  @override
  CourseCacheSnapshot? getCachedEnrolledSync() {
    final snapshot = readSyncCacheSnapshot<CourseSummary>(
      isReady: () => isScopedBoxReadySync(storageService, () => _enrolledBox),
      isHydrated: () =>
          safeIsBoxHydrated(storageService, enrolledHydrationDomain),
      readItems: () => List<CourseSummary>.unmodifiable(
        getCachedEnrolled().map((m) => m.toEntity()),
      ),
    );
    if (snapshot == null) return null;
    return CourseCacheSnapshot(
      items: snapshot.items,
      isHydrated: snapshot.isHydrated,
    );
  }

  @override
  CourseCacheSnapshot? getCachedArchivedSync() {
    final snapshot = readSyncCacheSnapshot<CourseSummary>(
      isReady: () => isScopedBoxReadySync(storageService, () => _archivedBox),
      isHydrated: () =>
          safeIsBoxHydrated(storageService, archivedHydrationDomain),
      readItems: () => List<CourseSummary>.unmodifiable(
        getCachedArchived().map((m) => m.toEntity()),
      ),
    );
    if (snapshot == null) return null;
    return CourseCacheSnapshot(
      items: snapshot.items,
      isHydrated: snapshot.isHydrated,
    );
  }

  @override
  List<CourseSummaryModel> getCachedEnrolled() {
    final items = _readModelsFromBox(_enrolledBox, isArchivedFallback: false);
    items.sort((a, b) {
      final aDate = a.enrollmentDate;
      final bDate = b.enrollmentDate;
      if (aDate != null && bDate != null) {
        final cmp = bDate.compareTo(aDate);
        if (cmp != 0) return cmp;
      } else if (aDate != null) {
        return -1;
      } else if (bDate != null) {
        return 1;
      }
      return a.courseName.toLowerCase().compareTo(b.courseName.toLowerCase());
    });
    return items;
  }

  @override
  List<CourseSummaryModel> getCachedArchived() {
    final items = _readModelsFromBox(_archivedBox, isArchivedFallback: true);
    items.sort(
      (a, b) =>
          a.courseName.toLowerCase().compareTo(b.courseName.toLowerCase()),
    );
    return items;
  }

  List<CourseSummaryModel> _readModelsFromBox(
    Box<String>? box, {
    required bool isArchivedFallback,
  }) {
    if (box == null || !box.isOpen) return <CourseSummaryModel>[];

    final models = <CourseSummaryModel>[];
    for (final rawKey in box.keys) {
      final keyStr = rawKey.toString();
      if (keyStr.startsWith(StorageKeys.metaPrefix)) continue;

      final rawValue = box.get(rawKey);
      if (rawValue == null || rawValue.trim().isEmpty) continue;
      try {
        final decoded = jsonDecode(rawValue);
        if (decoded is! Map) continue;
        final model = CourseSummaryModel.fromLocalJson(
          Map<String, dynamic>.from(decoded),
          isArchivedFallback: isArchivedFallback,
        );
        if (model != null) {
          models.add(model);
        }
      } catch (_) {
        // Ignore corrupt entry; next refresh overwrites it.
      }
    }
    return models;
  }

  @override
  Future<void> replaceEnrolledCourses(List<CourseSummaryModel> models) async {
    await _replaceBoxContents(
      box: _enrolledBox,
      boxBaseName: StorageKeys.coursesBox,
      hydrationDomain: enrolledHydrationDomain,
      models: models,
    );
  }

  @override
  Future<void> replaceArchivedCourses(List<CourseSummaryModel> models) async {
    await _replaceBoxContents(
      box: _archivedBox,
      boxBaseName: StorageKeys.archivedCoursesBox,
      hydrationDomain: archivedHydrationDomain,
      models: models,
    );
  }

  Future<void> _replaceBoxContents({
    required Box<String>? box,
    required String boxBaseName,
    required String hydrationDomain,
    required List<CourseSummaryModel> models,
  }) async {
    if (box == null || !box.isOpen) return;

    final validIds = <String>[];
    final entries = <String, String>{};
    for (final model in models) {
      if (model.courseId.trim().isEmpty) continue;
      validIds.add(model.courseId);
      entries[model.courseId] = jsonEncode(model.toLocalJson());
    }

    if (entries.isNotEmpty) {
      await box.putAll(entries);
    }

    await securityPurger.purgeRemovedCourses(
      boxBaseName: boxBaseName,
      authoritativeCourseIds: validIds,
    );

    await storageService.setBoxHydrated(hydrationDomain, true);
  }

  @override
  Future<void> purgeCourse(String courseId) {
    return securityPurger.purgeCourse(courseId);
  }
}
