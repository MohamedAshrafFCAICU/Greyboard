import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/announcement_comment.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/repositories/i_announcement_repository.dart';
import '../models/announcement_attachment_model.dart';
import '../models/announcement_comment_model.dart';
import '../models/announcement_model.dart';

abstract class IAnnouncementLocalDataSource {
  AnnouncementsCacheSnapshot? getCachedAnnouncementsSync(String courseId);

  List<AnnouncementModel> getCachedAnnouncements(String courseId);

  Future<List<AnnouncementModel>> replaceAnnouncements(
    String courseId,
    List<AnnouncementModel> models,
  );

  Future<List<AnnouncementModel>> upsertAnnouncement(
    String courseId,
    AnnouncementModel model,
  );

  Future<List<AnnouncementModel>> removeAnnouncement(
    String courseId,
    String announcementId,
  );

  Future<List<AnnouncementModel>> adjustCommentCount(
    String courseId,
    String announcementId,
    int delta,
  );

  Future<void> purgeCourseAnnouncements(String courseId);

  CommentsCacheSnapshot? getCachedCommentsSync(
    String courseId,
    String announcementId,
  );

  List<AnnouncementComment> getCachedComments(
    String courseId,
    String announcementId,
  );

  Future<List<AnnouncementComment>> replaceComments(
    String courseId,
    String announcementId,
    List<AnnouncementCommentModel> models,
  );

  Future<void> saveCommentsSnapshot(
    String courseId,
    String announcementId,
    List<AnnouncementComment> comments,
  );

  Future<void> removeAnnouncementComments(
    String courseId,
    String announcementId,
  );
}

class AnnouncementLocalDataSourceImpl implements IAnnouncementLocalDataSource {
  static const int currentEnvelopeVersion = 1;

  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const AnnouncementLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.announcementsBox);

  Box<String>? get _commentsBox =>
      storageService.getUserBox(StorageKeys.announcementCommentsBox);

  String _hydrationDomain(String courseId) =>
      'announcements_${courseId.trim()}';

  String _commentsKey(String courseId, String announcementId) =>
      '${courseId.trim()}::${announcementId.trim()}';

  String _commentsHydrationDomain(String courseId, String announcementId) =>
      'comments_${courseId.trim()}_${announcementId.trim()}';

  @override
  AnnouncementsCacheSnapshot? getCachedAnnouncementsSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;

    final snapshot = readSyncCacheSnapshot<CourseAnnouncement>(
      isReady: () => isScopedBoxReadySync(storageService, () => _box),
      isHydrated: () =>
          safeIsBoxHydrated(storageService, _hydrationDomain(trimmed)),
      readItems: () => List<CourseAnnouncement>.unmodifiable(
        getCachedAnnouncements(trimmed).map((m) => m.toEntity()),
      ),
    );
    if (snapshot == null) return null;
    if (!snapshot.isHydrated && snapshot.items.isEmpty) {
      return null;
    }
    return AnnouncementsCacheSnapshot(
      items: snapshot.items,
      isHydrated: snapshot.isHydrated,
    );
  }

  @override
  List<AnnouncementModel> getCachedAnnouncements(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return const <AnnouncementModel>[];
    final box = _box;
    if (box == null || !box.isOpen) return const <AnnouncementModel>[];

    final raw = box.get(trimmed);
    if (raw == null || raw.trim().isEmpty) {
      return const <AnnouncementModel>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <AnnouncementModel>[];
      if (decoded['_schemaVersion'] != currentEnvelopeVersion) {
        return const <AnnouncementModel>[];
      }
      final rawItems = decoded['items'];
      if (rawItems is! List) return const <AnnouncementModel>[];
      final models = rawItems
          .whereType<Map>()
          .map(
            (e) =>
                AnnouncementModel.fromLocalJson(Map<String, dynamic>.from(e)),
          )
          .whereType<AnnouncementModel>()
          .toList();
      _sortModels(models);
      return models;
    } catch (_) {
      return const <AnnouncementModel>[];
    }
  }

  @override
  Future<List<AnnouncementModel>> replaceAnnouncements(
    String courseId,
    List<AnnouncementModel> models,
  ) async {
    final trimmed = courseId.trim();
    final existing = getCachedAnnouncements(trimmed);
    final existingById = <String, AnnouncementModel>{
      for (final item in existing) item.id: item,
    };

    final merged = <AnnouncementModel>[];
    for (final item in models) {
      final prev = existingById[item.id];
      final canPreserveAttachments =
          item.attachments == null &&
          prev?.attachments != null &&
          prev!.attachmentCount == item.attachmentCount &&
          prev.isEdited == item.isEdited;
      if (canPreserveAttachments) {
        merged.add(
          item.copyWithModel(
            attachments: FieldUpdate<List<AnnouncementAttachmentModel>?>(
              prev.attachments
                  ?.map(
                    (a) => AnnouncementAttachmentModel(
                      id: a.id,
                      fileName: a.fileName,
                      fileExtension: a.fileExtension,
                      fileSize: a.fileSize,
                      createdOn: a.createdOn,
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        );
      } else {
        merged.add(item);
      }
    }

    _sortModels(merged);
    await _saveList(trimmed, merged);
    await storageService.setBoxHydrated(_hydrationDomain(trimmed), true);
    return merged;
  }

  @override
  Future<List<AnnouncementModel>> upsertAnnouncement(
    String courseId,
    AnnouncementModel model,
  ) async {
    final trimmed = courseId.trim();
    final current = List<AnnouncementModel>.of(getCachedAnnouncements(trimmed));
    final idx = current.indexWhere((a) => a.id == model.id);
    if (idx >= 0) {
      current[idx] = model;
    } else {
      current.insert(0, model);
    }
    _sortModels(current);
    await _saveList(trimmed, current);
    return current;
  }

  @override
  Future<List<AnnouncementModel>> removeAnnouncement(
    String courseId,
    String announcementId,
  ) async {
    final trimmed = courseId.trim();
    final current = getCachedAnnouncements(trimmed)
        .where((a) => a.id != announcementId)
        .toList();
    _sortModels(current);
    await _saveList(trimmed, current);
    await removeAnnouncementComments(trimmed, announcementId);
    return current;
  }

  @override
  Future<List<AnnouncementModel>> adjustCommentCount(
    String courseId,
    String announcementId,
    int delta,
  ) async {
    final trimmed = courseId.trim();
    final current = List<AnnouncementModel>.of(getCachedAnnouncements(trimmed));
    final idx = current.indexWhere((a) => a.id == announcementId);
    if (idx < 0) return current;

    final existing = current[idx];
    final nextCount = (existing.commentCount + delta).clamp(0, 1 << 30);
    current[idx] = existing.copyWithModel(commentCount: nextCount);
    await _saveList(trimmed, current);
    return current;
  }

  @override
  Future<void> purgeCourseAnnouncements(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await securityPurger.purgeCourseAnnouncements(trimmed);
    await storageService.setBoxHydrated(_hydrationDomain(trimmed), false);
  }

  @override
  CommentsCacheSnapshot? getCachedCommentsSync(
    String courseId,
    String announcementId,
  ) {
    final cId = courseId.trim();
    final aId = announcementId.trim();
    if (cId.isEmpty || aId.isEmpty) return null;

    final snapshot = readSyncCacheSnapshot<AnnouncementComment>(
      isReady: () => isScopedBoxReadySync(storageService, () => _commentsBox),
      isHydrated: () =>
          safeIsBoxHydrated(storageService, _commentsHydrationDomain(cId, aId)),
      readItems: () => getCachedComments(cId, aId),
    );
    if (snapshot == null) return null;
    if (!snapshot.isHydrated && snapshot.items.isEmpty) {
      return null;
    }
    return CommentsCacheSnapshot(
      items: snapshot.items,
      isHydrated: snapshot.isHydrated,
    );
  }

  @override
  List<AnnouncementComment> getCachedComments(
    String courseId,
    String announcementId,
  ) {
    final cId = courseId.trim();
    final aId = announcementId.trim();
    if (cId.isEmpty || aId.isEmpty) return const <AnnouncementComment>[];
    final box = _commentsBox;
    if (box == null || !box.isOpen) return const <AnnouncementComment>[];

    final raw = box.get(_commentsKey(cId, aId));
    if (raw == null || raw.trim().isEmpty) {
      return const <AnnouncementComment>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <AnnouncementComment>[];
      if (decoded['_schemaVersion'] != currentEnvelopeVersion) {
        return const <AnnouncementComment>[];
      }
      final rawItems = decoded['items'];
      if (rawItems is! List) return const <AnnouncementComment>[];
      return List<AnnouncementComment>.unmodifiable(
        rawItems
            .whereType<Map>()
            .map(
              (e) => AnnouncementCommentModel.fromLocalJson(
                Map<String, dynamic>.from(e),
              )?.toEntity(),
            )
            .whereType<AnnouncementComment>(),
      );
    } catch (_) {
      return const <AnnouncementComment>[];
    }
  }

  @override
  Future<List<AnnouncementComment>> replaceComments(
    String courseId,
    String announcementId,
    List<AnnouncementCommentModel> models,
  ) async {
    final cId = courseId.trim();
    final aId = announcementId.trim();
    final entities = List<AnnouncementComment>.unmodifiable(
      models.map((m) => m.toEntity()),
    );
    await saveCommentsSnapshot(cId, aId, entities);
    await storageService.setBoxHydrated(
      _commentsHydrationDomain(cId, aId),
      true,
    );
    return entities;
  }

  @override
  Future<void> saveCommentsSnapshot(
    String courseId,
    String announcementId,
    List<AnnouncementComment> comments,
  ) async {
    final cId = courseId.trim();
    final aId = announcementId.trim();
    final box = _commentsBox;
    if (box == null || !box.isOpen || cId.isEmpty || aId.isEmpty) return;

    final payload = <String, dynamic>{
      '_schemaVersion': currentEnvelopeVersion,
      'courseId': cId,
      'announcementId': aId,
      'hydratedAtUtc': DateTime.now().toUtc().toIso8601String(),
      'items': comments
          .map((c) => AnnouncementCommentModel.fromEntity(c).toLocalJson())
          .toList(growable: false),
    };
    await box.put(_commentsKey(cId, aId), jsonEncode(payload));
  }

  @override
  Future<void> removeAnnouncementComments(
    String courseId,
    String announcementId,
  ) async {
    final cId = courseId.trim();
    final aId = announcementId.trim();
    if (cId.isEmpty || aId.isEmpty) return;
    await securityPurger.purgeAnnouncementComments(cId, aId);
    await storageService.setBoxHydrated(
      _commentsHydrationDomain(cId, aId),
      false,
    );
  }

  Future<void> _saveList(
    String courseId,
    List<AnnouncementModel> models,
  ) async {
    final box = _box;
    if (box == null || !box.isOpen || courseId.isEmpty) return;
    final payload = <String, dynamic>{
      '_schemaVersion': currentEnvelopeVersion,
      'courseId': courseId,
      'hydratedAtUtc': DateTime.now().toUtc().toIso8601String(),
      'items': models.map((m) => m.toLocalJson()).toList(growable: false),
    };
    await box.put(courseId, jsonEncode(payload));
  }

  void _sortModels(List<AnnouncementModel> models) {
    models.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.createdOn.compareTo(a.createdOn);
    });
  }
}
