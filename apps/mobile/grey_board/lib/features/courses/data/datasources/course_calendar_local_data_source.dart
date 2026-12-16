import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_calendar_event.dart';
import '../models/course_calendar_event_model.dart';

abstract class ICourseCalendarLocalDataSource {
  CourseCalendarCacheSnapshot? getCachedCalendarSync(String courseId);

  List<CourseCalendarEvent> getCachedEvents(String courseId);

  Future<List<CourseCalendarEvent>> saveEventsSnapshot(
    String courseId,
    List<CourseCalendarEvent> events, {
    bool markHydrated = false,
  });

  Future<List<CourseCalendarEvent>> patchCreatedEvents(
    String courseId,
    List<CourseCalendarEvent> created,
  );

  Future<List<CourseCalendarEvent>> patchUpdatedEvent(
    String courseId,
    CourseCalendarEvent updated, {
    required bool updateAllInGroup,
    DateTime? nowUtcOverride,
  });

  Future<List<CourseCalendarEvent>> patchDeletedEvent(
    String courseId, {
    required String eventId,
    required bool deleteAll,
    String? recurrenceGroupId,
  });

  Future<void> purgeCourseCalendar(String courseId);
}

class CourseCalendarLocalDataSourceImpl
    implements ICourseCalendarLocalDataSource {
  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CourseCalendarLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.courseCalendarBox);

  String _hydrationDomain(String courseId) => 'calendar_${courseId.trim()}';

  @override
  CourseCalendarCacheSnapshot? getCachedCalendarSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    if (!isScopedBoxReadySync(storageService, () => _box)) return null;

    final box = _box!;
    final hasKey = box.containsKey(trimmed);
    final isHydrated = safeIsBoxHydrated(
      storageService,
      _hydrationDomain(trimmed),
    );
    if (!hasKey && !isHydrated) return null;

    return CourseCalendarCacheSnapshot(
      events: List<CourseCalendarEvent>.unmodifiable(getCachedEvents(trimmed)),
      isHydrated: isHydrated,
    );
  }

  @override
  List<CourseCalendarEvent> getCachedEvents(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return const <CourseCalendarEvent>[];
    final box = _box;
    if (box == null || !box.isOpen) return const <CourseCalendarEvent>[];

    final raw = box.get(trimmed);
    if (raw == null || raw.trim().isEmpty) {
      return const <CourseCalendarEvent>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <CourseCalendarEvent>[];
      final rawItems = decoded['items'];
      if (rawItems is! List) return const <CourseCalendarEvent>[];
      final events = <CourseCalendarEvent>[];
      for (final entry in rawItems) {
        if (entry is! Map) continue;
        final model = CourseCalendarEventModel.fromLocalJson(
          Map<String, dynamic>.from(entry),
          fallbackCourseId: trimmed,
        );
        if (model != null) {
          events.add(model);
        }
      }
      events.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
      return List<CourseCalendarEvent>.unmodifiable(events);
    } catch (_) {
      return const <CourseCalendarEvent>[];
    }
  }

  @override
  Future<List<CourseCalendarEvent>> saveEventsSnapshot(
    String courseId,
    List<CourseCalendarEvent> events, {
    bool markHydrated = false,
  }) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return const <CourseCalendarEvent>[];
    final sorted = List<CourseCalendarEvent>.of(events)
      ..sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    final unmodifiable = List<CourseCalendarEvent>.unmodifiable(sorted);

    final box = _box;
    if (box != null && box.isOpen) {
      final payload = <String, dynamic>{
        '_schemaVersion': CourseCalendarEventModel.currentSchemaVersion,
        'items': unmodifiable
            .map((e) => CourseCalendarEventModel.fromEntity(e).toLocalJson())
            .toList(growable: false),
      };
      await box.put(trimmed, jsonEncode(payload));
      if (markHydrated) {
        await storageService.setBoxHydrated(_hydrationDomain(trimmed), true);
      }
    }
    return unmodifiable;
  }

  @override
  Future<List<CourseCalendarEvent>> patchCreatedEvents(
    String courseId,
    List<CourseCalendarEvent> created,
  ) {
    final existing = getCachedEvents(courseId);
    final byId = <String, CourseCalendarEvent>{
      for (final item in existing) item.id: item,
      for (final item in created) item.id: item,
    };
    return saveEventsSnapshot(courseId, byId.values.toList(growable: false));
  }

  @override
  Future<List<CourseCalendarEvent>> patchUpdatedEvent(
    String courseId,
    CourseCalendarEvent updated, {
    required bool updateAllInGroup,
    DateTime? nowUtcOverride,
  }) {
    final existing = getCachedEvents(courseId);
    final nowUtc = (nowUtcOverride ?? DateTime.now()).toUtc();
    final groupId = updated.recurrenceGroupId;

    var found = false;
    final next = existing
        .map((item) {
          if (item.id == updated.id) {
            found = true;
            return updated;
          }
          if (updateAllInGroup &&
              updated.isRecurring &&
              groupId != null &&
              groupId.isNotEmpty &&
              item.recurrenceGroupId == groupId &&
              !item.startDateTime.isBefore(nowUtc)) {
            return item.copyWith(
              title: updated.title,
              description: updated.description,
              clearDescription: updated.description == null,
              eventType: updated.eventType,
              colorHex: updated.colorHex,
            );
          }
          return item;
        })
        .toList(growable: true);

    if (!found) {
      next.add(updated);
    }
    return saveEventsSnapshot(courseId, next);
  }

  @override
  Future<List<CourseCalendarEvent>> patchDeletedEvent(
    String courseId, {
    required String eventId,
    required bool deleteAll,
    String? recurrenceGroupId,
  }) {
    final existing = getCachedEvents(courseId);
    final target = existing.where((e) => e.id == eventId).firstOrNull;
    final groupId = recurrenceGroupId ?? target?.recurrenceGroupId;

    final next = existing
        .where((item) {
          if (deleteAll && groupId != null && groupId.isNotEmpty) {
            return item.recurrenceGroupId != groupId;
          }
          return item.id != eventId;
        })
        .toList(growable: false);

    return saveEventsSnapshot(courseId, next);
  }

  @override
  Future<void> purgeCourseCalendar(String courseId) async {
    await securityPurger.purgeCourseCalendar(courseId);
    await storageService.setBoxHydrated(_hydrationDomain(courseId), false);
  }
}
