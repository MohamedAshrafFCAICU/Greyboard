import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_cache_snapshot.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_enums.dart';
import '../../domain/entities/course_summary.dart';
import '../models/course_detail_model.dart';
import '../models/course_summary_model.dart';

abstract class ICourseLocalDataSource {
  CourseCacheSnapshot? getCachedEnrolledSync();

  CourseCacheSnapshot? getCachedArchivedSync();

  CourseDetail? getCachedCourseDetailSync(
    String courseId, {
    bool? isArchivedHint,
  });

  bool isCourseArchivedSync(String courseId);

  StudentIdGenerationType? getKnownIdGenTypeSync(String courseId);

  List<CourseSummaryModel> getCachedEnrolled();

  List<CourseSummaryModel> getCachedArchived();

  Future<void> replaceEnrolledCourses(List<CourseSummaryModel> models);

  Future<void> replaceArchivedCourses(List<CourseSummaryModel> models);

  Future<void> saveCourseDetail(CourseDetailModel model);

  Future<void> patchCourseSummaryFromDetail(CourseDetailModel model);

  Future<void> moveCourseArchiveState(
    CourseDetailModel detail, {
    required bool isArchived,
  });

  Future<CourseDetail?> syncLocalArchiveState(
    String courseId, {
    required bool isArchived,
  });

  Future<CourseDetail?> patchCourseStudentCount(
    String courseId,
    int studentCount,
  );

  Future<void> purgeCourse(String courseId);

  Future<void> purgeCourseAnnouncements(String courseId);

  Future<void> purgeCourseContent(String courseId);

  Future<void> purgeCoursePeople(String courseId);

  Future<void> purgeCourseAttendance(String courseId);

  Future<void> purgeCourseCalendar(String courseId);

  Future<void> purgeCourseClasswork(String courseId);

  Future<void> purgeCourseGrades(String courseId);

  void notifyCourseCalendarInvalidated(String courseId);

  void notifyCourseGradesInvalidated(String courseId);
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

  Box<String>? get _detailsBox =>
      storageService.getUserBox(StorageKeys.courseDetailsBox);

  @override
  bool isCourseArchivedSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return false;
    final archivedBox = _archivedBox;
    if (archivedBox != null &&
        archivedBox.isOpen &&
        archivedBox.containsKey(trimmed)) {
      return true;
    }
    return false;
  }

  @override
  StudentIdGenerationType? getKnownIdGenTypeSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;

    final detailRaw = _detailsBox?.isOpen == true
        ? _detailsBox!.get(trimmed)
        : null;
    if (detailRaw != null && detailRaw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(detailRaw);
        if (decoded is Map) {
          final model = CourseDetailModel.fromLocalJson(
            Map<String, dynamic>.from(decoded),
          );
          if (model?.idGenType != null) return model!.idGenType;
        }
      } catch (_) {}
    }

    for (final box in [_enrolledBox, _archivedBox]) {
      if (box == null || !box.isOpen) continue;
      final raw = box.get(trimmed);
      if (raw == null || raw.trim().isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final summary = CourseSummaryModel.fromLocalJson(
            Map<String, dynamic>.from(decoded),
          );
          if (summary?.idGenType != null) return summary!.idGenType;
        }
      } catch (_) {}
    }

    return null;
  }

  @override
  CourseDetail? getCachedCourseDetailSync(
    String courseId, {
    bool? isArchivedHint,
  }) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    final box = _detailsBox;
    if (box == null || !box.isOpen) return null;

    final raw = box.get(trimmed);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final model = CourseDetailModel.fromLocalJson(
        Map<String, dynamic>.from(decoded),
      );
      if (model == null) return null;
      final resolvedArchived =
          isArchivedHint ?? (isCourseArchivedSync(trimmed) || model.isArchived);
      return model.toEntity(
        isArchivedOverride: resolvedArchived,
        idGenTypeOverride: model.idGenType ?? getKnownIdGenTypeSync(trimmed),
      );
    } catch (_) {
      return null;
    }
  }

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
  Future<void> saveCourseDetail(CourseDetailModel model) async {
    final box = _detailsBox;
    if (box == null || !box.isOpen || model.courseId.trim().isEmpty) return;
    await box.put(model.courseId.trim(), jsonEncode(model.toLocalJson()));
  }

  @override
  Future<void> patchCourseSummaryFromDetail(CourseDetailModel model) async {
    final id = model.courseId.trim();
    if (id.isEmpty) return;

    await _patchSingleBoxSummary(_enrolledBox, id, model, isArchived: false);
    await _patchSingleBoxSummary(_archivedBox, id, model, isArchived: true);
  }

  @override
  Future<CourseDetail?> patchCourseStudentCount(
    String courseId,
    int studentCount,
  ) async {
    final id = courseId.trim();
    if (id.isEmpty) return null;
    final clampedCount = studentCount < 0 ? 0 : studentCount;

    CourseDetail? updatedDetail;
    final detailsBox = _detailsBox;
    if (detailsBox != null && detailsBox.isOpen) {
      final raw = detailsBox.get(id);
      if (raw != null && raw.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            final model = CourseDetailModel.fromLocalJson(
              Map<String, dynamic>.from(decoded),
            );
            if (model != null) {
              final patchedModel = model.copyWith(
                numberOfStudentsEnrolled: clampedCount,
              );
              await saveCourseDetail(patchedModel);
              updatedDetail = patchedModel.toEntity(
                isArchivedOverride:
                    isCourseArchivedSync(id) || patchedModel.isArchived,
                idGenTypeOverride:
                    patchedModel.idGenType ?? getKnownIdGenTypeSync(id),
              );
            }
          }
        } catch (_) {}
      }
    }

    CourseSummaryModel updateCount(CourseSummaryModel existing, bool archived) {
      return CourseSummaryModel(
        courseId: existing.courseId,
        courseName: existing.courseName,
        courseCode: existing.courseCode,
        description: existing.description,
        coverImageUrl: existing.coverImageUrl,
        numberOfStudentsEnrolled: clampedCount,
        creatorName: existing.creatorName,
        userRole: existing.userRole,
        enrollmentDate: existing.enrollmentDate,
        idGenType: existing.idGenType,
        isArchived: archived,
        allowDeviceDownload: existing.allowDeviceDownload,
        restrictToSingleDevice: existing.restrictToSingleDevice,
      );
    }

    await _updateBoxSummary(
      _enrolledBox,
      id,
      isArchived: false,
      transform: (existing) => updateCount(existing, false),
    );
    await _updateBoxSummary(
      _archivedBox,
      id,
      isArchived: true,
      transform: (existing) => updateCount(existing, true),
    );

    return updatedDetail;
  }

  Future<void> _patchSingleBoxSummary(
    Box<String>? box,
    String courseId,
    CourseDetailModel detail, {
    required bool isArchived,
  }) async {
    await _updateBoxSummary(
      box,
      courseId,
      isArchived: isArchived,
      transform: (existing) => CourseSummaryModel(
        courseId: existing.courseId,
        courseName: detail.courseName,
        courseCode: detail.courseCode,
        description: detail.description,
        coverImageUrl: detail.coverImageUrl,
        numberOfStudentsEnrolled: detail.numberOfStudentsEnrolled,
        creatorName: existing.creatorName,
        userRole: detail.userRole,
        enrollmentDate: existing.enrollmentDate,
        idGenType: detail.idGenType ?? existing.idGenType,
        isArchived: isArchived,
        allowDeviceDownload: detail.allowDeviceDownload,
        restrictToSingleDevice: detail.restrictToSingleDevice,
      ),
    );
  }

  @override
  Future<void> moveCourseArchiveState(
    CourseDetailModel detail, {
    required bool isArchived,
  }) async {
    final id = detail.courseId.trim();
    if (id.isEmpty) return;

    final normalizedDetail = detail.copyWith(isArchived: isArchived);
    await saveCourseDetail(normalizedDetail);

    final existing =
        _readSingleSummary(_enrolledBox, id, isArchivedFallback: false) ??
        _readSingleSummary(_archivedBox, id, isArchivedFallback: true);

    final movedSummary = CourseSummaryModel(
      courseId: id,
      courseName: normalizedDetail.courseName,
      courseCode: normalizedDetail.courseCode,
      description: normalizedDetail.description,
      coverImageUrl: normalizedDetail.coverImageUrl,
      numberOfStudentsEnrolled: normalizedDetail.numberOfStudentsEnrolled,
      creatorName: existing?.creatorName ?? '',
      userRole: normalizedDetail.userRole,
      enrollmentDate: existing?.enrollmentDate,
      idGenType: normalizedDetail.idGenType ?? existing?.idGenType,
      isArchived: isArchived,
      allowDeviceDownload: normalizedDetail.allowDeviceDownload,
      restrictToSingleDevice: normalizedDetail.restrictToSingleDevice,
    );

    final targetBox = isArchived ? _archivedBox : _enrolledBox;
    final sourceBox = isArchived ? _enrolledBox : _archivedBox;
    if (targetBox != null && targetBox.isOpen) {
      await targetBox.put(id, jsonEncode(movedSummary.toLocalJson()));
    }
    if (sourceBox != null && sourceBox.isOpen && sourceBox.containsKey(id)) {
      await sourceBox.delete(id);
    }
  }

  @override
  Future<CourseDetail?> syncLocalArchiveState(
    String courseId, {
    required bool isArchived,
  }) async {
    final id = courseId.trim();
    if (id.isEmpty) return null;

    CourseDetailModel? updatedDetailModel;
    final detailsBox = _detailsBox;
    if (detailsBox != null && detailsBox.isOpen) {
      final raw = detailsBox.get(id);
      if (raw != null && raw.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            final parsed = CourseDetailModel.fromLocalJson(
              Map<String, dynamic>.from(decoded),
            );
            if (parsed != null) {
              updatedDetailModel = parsed.copyWith(isArchived: isArchived);
              await saveCourseDetail(updatedDetailModel);
            }
          }
        } catch (_) {}
      }
    }

    final existing =
        _readSingleSummary(_enrolledBox, id, isArchivedFallback: false) ??
        _readSingleSummary(_archivedBox, id, isArchivedFallback: true);
    if (existing != null) {
      final moved = CourseSummaryModel(
        courseId: existing.courseId,
        courseName: existing.courseName,
        courseCode: existing.courseCode,
        description: existing.description,
        coverImageUrl: existing.coverImageUrl,
        numberOfStudentsEnrolled: existing.numberOfStudentsEnrolled,
        creatorName: existing.creatorName,
        userRole: existing.userRole,
        enrollmentDate: existing.enrollmentDate,
        idGenType: existing.idGenType,
        isArchived: isArchived,
        allowDeviceDownload: existing.allowDeviceDownload,
        restrictToSingleDevice: existing.restrictToSingleDevice,
      );
      final targetBox = isArchived ? _archivedBox : _enrolledBox;
      final sourceBox = isArchived ? _enrolledBox : _archivedBox;
      if (targetBox != null && targetBox.isOpen) {
        await targetBox.put(id, jsonEncode(moved.toLocalJson()));
      }
      if (sourceBox != null && sourceBox.isOpen && sourceBox.containsKey(id)) {
        await sourceBox.delete(id);
      }
    }

    return updatedDetailModel?.toEntity(
      isArchivedOverride: isArchived,
      idGenTypeOverride:
          updatedDetailModel.idGenType ?? getKnownIdGenTypeSync(id),
    );
  }

  CourseSummaryModel? _readSingleSummary(
    Box<String>? box,
    String courseId, {
    required bool isArchivedFallback,
  }) {
    if (box == null || !box.isOpen || !box.containsKey(courseId)) return null;
    final raw = box.get(courseId);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return CourseSummaryModel.fromLocalJson(
        Map<String, dynamic>.from(decoded),
        isArchivedFallback: isArchivedFallback,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _updateBoxSummary(
    Box<String>? box,
    String courseId, {
    required bool isArchived,
    required CourseSummaryModel Function(CourseSummaryModel existing) transform,
  }) async {
    if (box == null || !box.isOpen || !box.containsKey(courseId)) return;
    final raw = box.get(courseId);
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final existing = CourseSummaryModel.fromLocalJson(
        Map<String, dynamic>.from(decoded),
        isArchivedFallback: isArchived,
      );
      if (existing == null) return;

      final updated = transform(existing);
      await box.put(courseId, jsonEncode(updated.toLocalJson()));
    } catch (_) {}
  }

  @override
  Future<void> purgeCourse(String courseId) {
    return securityPurger.purgeCourse(courseId);
  }

  @override
  Future<void> purgeCourseAnnouncements(String courseId) async {
    await securityPurger.purgeCourseAnnouncements(courseId);
    await storageService.setBoxHydrated(
      'announcements_${courseId.trim()}',
      false,
    );
  }

  @override
  Future<void> purgeCourseContent(String courseId) async {
    await securityPurger.purgeCourseContent(courseId);
    await storageService.setBoxHydrated('content_${courseId.trim()}', false);
  }

  @override
  Future<void> purgeCoursePeople(String courseId) async {
    await securityPurger.purgeCoursePeople(courseId);
    await storageService.setBoxHydrated('people_${courseId.trim()}', false);
  }

  @override
  Future<void> purgeCourseAttendance(String courseId) async {
    await securityPurger.purgeCourseAttendance(courseId);
    final trimmed = courseId.trim();
    await storageService.setBoxHydrated(
      'attendance_instructor_$trimmed',
      false,
    );
    await storageService.setBoxHydrated('attendance_student_$trimmed', false);
  }

  @override
  Future<void> purgeCourseCalendar(String courseId) async {
    await securityPurger.purgeCourseCalendar(courseId);
    await storageService.setBoxHydrated('calendar_${courseId.trim()}', false);
  }

  @override
  Future<void> purgeCourseClasswork(String courseId) async {
    await securityPurger.purgeCourseClasswork(courseId);
    await storageService.setBoxHydrated(
      'assignments_${courseId.trim()}',
      false,
    );
  }

  @override
  Future<void> purgeCourseGrades(String courseId) async {
    await securityPurger.purgeCourseGrades(courseId);
    final trimmed = courseId.trim();
    await storageService.setBoxHydrated('grades_instructor_$trimmed', false);
    await storageService.setBoxHydrated('grades_student_$trimmed', false);
  }

  @override
  void notifyCourseCalendarInvalidated(String courseId) {
    securityPurger.notifyCourseCalendarInvalidated(courseId);
  }

  @override
  void notifyCourseGradesInvalidated(String courseId) {
    securityPurger.notifyCourseGradesInvalidated(courseId);
  }
}
