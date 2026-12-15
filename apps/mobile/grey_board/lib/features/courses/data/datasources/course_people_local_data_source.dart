import 'dart:async';
import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_member.dart';
import '../models/course_member_model.dart';

abstract class ICoursePeopleLocalDataSource {
  CoursePeopleCacheSnapshot? getCachedPeopleSync(String courseId);

  CoursePeopleSnapshot? getCachedPeople(String courseId);

  Future<CoursePeopleSnapshot> saveSnapshot(
    CoursePeopleSnapshot snapshot, {
    bool markHydrated = false,
  });

  Future<void> purgeCoursePeople(String courseId);
}

class CoursePeopleLocalDataSourceImpl implements ICoursePeopleLocalDataSource {
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CoursePeopleLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.coursePeopleBox);

  String _hydrationDomain(String courseId) => 'people_${courseId.trim()}';

  @override
  CoursePeopleCacheSnapshot? getCachedPeopleSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    if (!isScopedBoxReadySync(storageService, () => _box)) return null;

    final isHydrated = safeIsBoxHydrated(
      storageService,
      _hydrationDomain(trimmed),
    );
    final cached = getCachedPeople(trimmed);
    if (cached == null) {
      if (!isHydrated) return null;
      return CoursePeopleCacheSnapshot(
        snapshot: CoursePeopleSnapshot(courseId: trimmed, numberOfStudents: 0),
        isHydrated: true,
      );
    }
    return CoursePeopleCacheSnapshot(snapshot: cached, isHydrated: isHydrated);
  }

  @override
  CoursePeopleSnapshot? getCachedPeople(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    final box = _box;
    if (box == null || !box.isOpen) return null;

    final raw = box.get(trimmed);
    if (raw == null || raw.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final bundle = CoursePeopleBundleModel.fromLocalJson(
        Map<String, dynamic>.from(decoded),
        fallbackCourseId: trimmed,
      );
      return bundle?.toEntity();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<CoursePeopleSnapshot> saveSnapshot(
    CoursePeopleSnapshot snapshot, {
    bool markHydrated = false,
  }) async {
    final trimmed = snapshot.courseId.trim();
    final normalized = _normalizeSnapshot(snapshot.copyWith(courseId: trimmed));
    final box = _box;
    if (box != null && box.isOpen && trimmed.isNotEmpty) {
      final bundle = CoursePeopleBundleModel.fromEntity(normalized);
      await box.put(trimmed, jsonEncode(bundle.toLocalJson()));
      if (markHydrated) {
        await storageService.setBoxHydrated(_hydrationDomain(trimmed), true);
      }
    }
    return normalized;
  }

  @override
  Future<void> purgeCoursePeople(String courseId) async {
    await securityPurger.purgeCoursePeople(courseId);
    await storageService.setBoxHydrated(_hydrationDomain(courseId), false);
  }

  static CoursePeopleSnapshot _normalizeSnapshot(
    CoursePeopleSnapshot snapshot,
  ) {
    final instructors = List<CourseMember>.of(snapshot.instructors)
      ..sort(_compareMembers);
    final students = List<CourseMember>.of(snapshot.students)
      ..sort(_compareMembers);
    final pending = List<WaitingListRequest>.of(snapshot.pendingRequests)
      ..sort((a, b) => a.requestedAt.compareTo(b.requestedAt));

    return CoursePeopleSnapshot(
      courseId: snapshot.courseId,
      numberOfStudents: snapshot.numberOfStudents < 0
          ? 0
          : snapshot.numberOfStudents,
      instructors: List<CourseMember>.unmodifiable(instructors),
      students: List<CourseMember>.unmodifiable(students),
      pendingRequests: List<WaitingListRequest>.unmodifiable(pending),
    );
  }

  static int _compareMembers(CourseMember a, CourseMember b) {
    final nameCmp = a.fullName.toLowerCase().compareTo(
      b.fullName.toLowerCase(),
    );
    if (nameCmp != 0) return nameCmp;
    return a.email.toLowerCase().compareTo(b.email.toLowerCase());
  }
}
