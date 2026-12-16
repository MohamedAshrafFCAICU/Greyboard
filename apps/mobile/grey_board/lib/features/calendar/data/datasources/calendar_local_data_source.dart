import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/calendar_event.dart';
import '../models/aggregated_calendar_event_model.dart';

abstract class ICalendarLocalDataSource {
  CalendarCacheSnapshot? getCachedCalendarSync();

  List<CalendarEvent> getCachedEvents();

  Future<List<CalendarEvent>> saveEventsSnapshot(
    List<CalendarEvent> events, {
    bool markHydrated = false,
  });

  Future<List<CalendarEvent>> patchCreatedEvents(List<CalendarEvent> created);

  Future<List<CalendarEvent>> patchUpdatedEvent(
    CalendarEvent updated, {
    required bool updateAllInGroup,
    DateTime? nowUtcOverride,
  });

  Future<List<CalendarEvent>> patchDeletedEvent({
    required String eventId,
    required bool deleteAll,
    String? recurrenceGroupId,
  });

  Future<List<CalendarEvent>?> pruneCourseEvents(String courseId);
}

class CalendarLocalDataSourceImpl implements ICalendarLocalDataSource {
  static const String _cacheKey = 'aggregated_events';
  static const String _hydrationDomain = 'personal_calendar';

  final StorageService storageService;

  const CalendarLocalDataSourceImpl({required this.storageService});

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.personalCalendarBox);

  @override
  CalendarCacheSnapshot? getCachedCalendarSync() {
    if (!isScopedBoxReadySync(storageService, () => _box)) return null;

    final box = _box!;
    final hasKey = box.containsKey(_cacheKey);
    final isHydrated = safeIsBoxHydrated(storageService, _hydrationDomain);
    if (!hasKey && !isHydrated) return null;

    return CalendarCacheSnapshot(
      events: List<CalendarEvent>.unmodifiable(getCachedEvents()),
      isHydrated: isHydrated,
    );
  }

  @override
  List<CalendarEvent> getCachedEvents() {
    final box = _box;
    if (box == null || !box.isOpen) return const <CalendarEvent>[];

    final raw = box.get(_cacheKey);
    if (raw == null || raw.trim().isEmpty) {
      return const <CalendarEvent>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <CalendarEvent>[];
      final rawItems = decoded['items'];
      if (rawItems is! List) return const <CalendarEvent>[];
      final events = <CalendarEvent>[];
      for (final entry in rawItems) {
        if (entry is! Map) continue;
        final model = AggregatedCalendarEventModel.fromLocalJson(
          Map<String, dynamic>.from(entry),
        );
        if (model != null) {
          events.add(model);
        }
      }
      events.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
      return List<CalendarEvent>.unmodifiable(events);
    } catch (_) {
      return const <CalendarEvent>[];
    }
  }

  @override
  Future<List<CalendarEvent>> saveEventsSnapshot(
    List<CalendarEvent> events, {
    bool markHydrated = false,
  }) async {
    final sorted = List<CalendarEvent>.of(events)
      ..sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    final unmodifiable = List<CalendarEvent>.unmodifiable(sorted);

    final box = _box;
    if (box != null && box.isOpen) {
      final payload = <String, dynamic>{
        '_schemaVersion': AggregatedCalendarEventModel.currentSchemaVersion,
        'items': unmodifiable
            .map(
              (e) => AggregatedCalendarEventModel.fromEntity(e).toLocalJson(),
            )
            .toList(growable: false),
      };
      await box.put(_cacheKey, jsonEncode(payload));
      if (markHydrated) {
        await storageService.setBoxHydrated(_hydrationDomain, true);
      }
    }
    return unmodifiable;
  }

  @override
  Future<List<CalendarEvent>> patchCreatedEvents(List<CalendarEvent> created) {
    final existing = getCachedEvents();
    final byId = <String, CalendarEvent>{
      for (final item in existing) item.id: item,
      for (final item in created) item.id: item,
    };
    return saveEventsSnapshot(byId.values.toList(growable: false));
  }

  @override
  Future<List<CalendarEvent>> patchUpdatedEvent(
    CalendarEvent updated, {
    required bool updateAllInGroup,
    DateTime? nowUtcOverride,
  }) {
    final existing = getCachedEvents();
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
              updated.isPersonal &&
              item.isPersonal &&
              updated.isRecurring &&
              groupId != null &&
              groupId.isNotEmpty &&
              item.recurrenceGroupId == groupId &&
              !item.startDateTime.isBefore(nowUtc)) {
            return item.copyWith(
              title: updated.title,
              description: updated.description,
              clearDescription: updated.description == null,
              colorHex: updated.colorHex,
            );
          }
          return item;
        })
        .toList(growable: true);

    if (!found) {
      next.add(updated);
    }
    return saveEventsSnapshot(next);
  }

  @override
  Future<List<CalendarEvent>> patchDeletedEvent({
    required String eventId,
    required bool deleteAll,
    String? recurrenceGroupId,
  }) {
    final existing = getCachedEvents();
    final target = existing.where((e) => e.id == eventId).firstOrNull;
    final groupId = recurrenceGroupId ?? target?.recurrenceGroupId;

    final next = existing
        .where((item) {
          if (deleteAll &&
              item.isPersonal &&
              groupId != null &&
              groupId.isNotEmpty) {
            return item.recurrenceGroupId != groupId;
          }
          return item.id != eventId;
        })
        .toList(growable: false);

    return saveEventsSnapshot(next);
  }

  @override
  Future<List<CalendarEvent>?> pruneCourseEvents(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    final box = _box;
    if (box == null || !box.isOpen || !box.containsKey(_cacheKey)) {
      return null;
    }

    final existing = getCachedEvents();
    final filtered = existing
        .where((e) => !(e.isCourse && e.courseId == trimmed))
        .toList(growable: false);
    if (filtered.length == existing.length) return null;
    return saveEventsSnapshot(filtered);
  }
}
