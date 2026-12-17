import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_live_session.dart';
import '../../domain/repositories/i_course_live_sessions_repository.dart';
import '../models/course_live_session_model.dart';

abstract class ICourseLiveSessionsLocalDataSource {
  CourseLiveSessionsCacheSnapshot? getCachedLiveSessionsSync(String courseId);

  List<CourseLiveSessionModel> getCachedLiveSessions(String courseId);

  Future<List<CourseLiveSessionModel>> replaceLiveSessions(
    String courseId,
    List<CourseLiveSessionModel> models,
  );

  Future<List<CourseLiveSessionModel>> upsertLiveSession(
    String courseId,
    CourseLiveSessionModel model,
  );

  Future<List<CourseLiveSessionModel>> removeLiveSession(
    String courseId,
    String sessionId,
  );

  Future<List<CourseLiveSessionModel>> markSessionLive(
    String courseId,
    String sessionId,
  );

  Future<void> clearHydrationFlag(String courseId);

  Future<void> purgeCourseLiveSessions(String courseId);
}

/// Encrypted Hive (`live_sessions_box`) cache storing strictly safe
/// [CourseLiveSession] metadata per `courseId`.
class CourseLiveSessionsLocalDataSourceImpl
    implements ICourseLiveSessionsLocalDataSource {
  static const int currentEnvelopeVersion = 1;

  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CourseLiveSessionsLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.liveSessionsBox);

  String _hydrationDomain(String courseId) =>
      'live_sessions_${courseId.trim()}';

  @override
  CourseLiveSessionsCacheSnapshot? getCachedLiveSessionsSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;

    final snapshot = readSyncCacheSnapshot<CourseLiveSession>(
      isReady: () => isScopedBoxReadySync(storageService, () => _box),
      isHydrated: () =>
          safeIsBoxHydrated(storageService, _hydrationDomain(trimmed)),
      readItems: () => List<CourseLiveSession>.unmodifiable(
        getCachedLiveSessions(trimmed).map((m) => m.toEntity()),
      ),
    );
    if (snapshot == null) return null;
    if (!snapshot.isHydrated && snapshot.items.isEmpty) return null;
    return CourseLiveSessionsCacheSnapshot(
      sessions: snapshot.items,
      isHydrated: snapshot.isHydrated,
    );
  }

  @override
  List<CourseLiveSessionModel> getCachedLiveSessions(String courseId) {
    final decoded = _readEnvelope(courseId);
    if (decoded == null) return const <CourseLiveSessionModel>[];
    final rawItems = decoded['items'];
    if (rawItems is! List) return const <CourseLiveSessionModel>[];
    final models = rawItems
        .whereType<Map>()
        .map(
          (e) => CourseLiveSessionModel.fromLocalJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .whereType<CourseLiveSessionModel>()
        .toList();
    sortModels(models);
    return models;
  }

  @override
  Future<List<CourseLiveSessionModel>> replaceLiveSessions(
    String courseId,
    List<CourseLiveSessionModel> models,
  ) async {
    final trimmed = courseId.trim();
    final sorted = List<CourseLiveSessionModel>.of(models);
    sortModels(sorted);
    await _saveEnvelope(trimmed, sorted);
    await storageService.setBoxHydrated(_hydrationDomain(trimmed), true);
    return sorted;
  }

  @override
  Future<List<CourseLiveSessionModel>> upsertLiveSession(
    String courseId,
    CourseLiveSessionModel model,
  ) async {
    final trimmed = courseId.trim();
    final current = List<CourseLiveSessionModel>.of(
      getCachedLiveSessions(trimmed),
    );
    final idx = current.indexWhere((s) => s.id == model.id);
    if (idx >= 0) {
      current[idx] = model;
    } else {
      current.add(model);
    }
    sortModels(current);
    await _saveEnvelope(trimmed, current);
    return current;
  }

  @override
  Future<List<CourseLiveSessionModel>> removeLiveSession(
    String courseId,
    String sessionId,
  ) async {
    final trimmed = courseId.trim();
    final current = getCachedLiveSessions(trimmed)
        .where((s) => s.id != sessionId.trim())
        .toList();
    sortModels(current);
    await _saveEnvelope(trimmed, current);
    return current;
  }

  @override
  Future<List<CourseLiveSessionModel>> markSessionLive(
    String courseId,
    String sessionId,
  ) async {
    final trimmed = courseId.trim();
    final current = List<CourseLiveSessionModel>.of(
      getCachedLiveSessions(trimmed),
    );
    final idx = current.indexWhere((s) => s.id == sessionId.trim());
    if (idx < 0) return current;
    final target = current[idx];
    if (target.status == LiveSessionStatus.scheduled) {
      current[idx] = CourseLiveSessionModel.fromEntity(
        target.copyWith(
          status: LiveSessionStatus.live,
          startedAtUtc: target.startedAtUtc ?? DateTime.now().toUtc(),
        ),
      );
      sortModels(current);
      await _saveEnvelope(trimmed, current);
    }
    return current;
  }

  @override
  Future<void> clearHydrationFlag(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await storageService.setBoxHydrated(_hydrationDomain(trimmed), false);
  }

  @override
  Future<void> purgeCourseLiveSessions(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await securityPurger.purgeCourseLiveSessions(trimmed);
  }

  Map<String, dynamic>? _readEnvelope(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;
    final box = _box;
    if (box == null || !box.isOpen) return null;
    final raw = box.get(trimmed);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      if (decoded['_schemaVersion'] != currentEnvelopeVersion) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveEnvelope(
    String courseId,
    List<CourseLiveSessionModel> items,
  ) async {
    final box = _box;
    if (box == null || !box.isOpen || courseId.isEmpty) return;
    final payload = <String, dynamic>{
      '_schemaVersion': currentEnvelopeVersion,
      'courseId': courseId,
      'hydratedAtUtc': DateTime.now().toUtc().toIso8601String(),
      'items': items.map((m) => m.toLocalJson()).toList(growable: false),
    };
    await box.put(courseId, jsonEncode(payload));
  }

  static void sortModels(List<CourseLiveSessionModel> models) {
    models.sort((a, b) {
      final aLive = a.status == LiveSessionStatus.live ? 1 : 0;
      final bLive = b.status == LiveSessionStatus.live ? 1 : 0;
      if (aLive != bLive) return bLive.compareTo(aLive);
      return b.createdOnUtc.compareTo(a.createdOnUtc);
    });
  }
}
