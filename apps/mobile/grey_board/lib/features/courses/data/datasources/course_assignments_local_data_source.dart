import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/assignment_submission.dart';
import '../../domain/entities/course_assignment.dart';
import '../../domain/repositories/i_course_assignments_repository.dart';
import '../models/assignment_submission_model.dart';
import '../models/course_assignment_model.dart';

abstract class ICourseAssignmentsLocalDataSource {
  CourseAssignmentsCacheSnapshot? getCachedAssignmentsSync(String courseId);

  List<CourseAssignmentModel> getCachedAssignments(String courseId);

  Map<String, StudentAssignmentSubmission?> getCachedMySubmissions(
    String courseId,
  );

  Future<List<CourseAssignmentModel>> replaceAssignments(
    String courseId,
    List<CourseAssignmentModel> models,
  );

  Future<List<CourseAssignmentModel>> upsertAssignment(
    String courseId,
    CourseAssignmentModel model,
  );

  Future<List<CourseAssignmentModel>> removeAssignment(
    String courseId,
    String assignmentId,
  );

  Future<List<CourseAssignmentModel>> adjustSubmissionCount(
    String courseId,
    String assignmentId,
    int delta,
  );

  Future<Map<String, StudentAssignmentSubmission?>> saveMySubmission(
    String courseId,
    String assignmentId,
    StudentAssignmentSubmissionModel? submission,
  );

  Future<List<CourseAssignmentModel>> markAssignmentPublished(
    String courseId,
    String assignmentId,
  );

  Future<void> purgeCourseClasswork(String courseId);
}

class CourseAssignmentsLocalDataSourceImpl
    implements ICourseAssignmentsLocalDataSource {
  static const int currentEnvelopeVersion = 1;

  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CourseAssignmentsLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.assignmentsBox);

  String _hydrationDomain(String courseId) => 'assignments_${courseId.trim()}';

  @override
  CourseAssignmentsCacheSnapshot? getCachedAssignmentsSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;

    final snapshot = readSyncCacheSnapshot<CourseAssignment>(
      isReady: () => isScopedBoxReadySync(storageService, () => _box),
      isHydrated: () =>
          safeIsBoxHydrated(storageService, _hydrationDomain(trimmed)),
      readItems: () => List<CourseAssignment>.unmodifiable(
        getCachedAssignments(trimmed).map((m) => m.toEntity()),
      ),
    );
    if (snapshot == null) return null;
    if (!snapshot.isHydrated && snapshot.items.isEmpty) {
      return null;
    }
    return CourseAssignmentsCacheSnapshot(
      assignments: snapshot.items,
      mySubmissionsByAssignmentId:
          Map<String, StudentAssignmentSubmission?>.unmodifiable(
            getCachedMySubmissions(trimmed),
          ),
      isHydrated: snapshot.isHydrated,
    );
  }

  @override
  List<CourseAssignmentModel> getCachedAssignments(String courseId) {
    final decoded = _readEnvelope(courseId);
    if (decoded == null) return const <CourseAssignmentModel>[];
    final rawItems = decoded['items'];
    if (rawItems is! List) return const <CourseAssignmentModel>[];
    final models = rawItems
        .whereType<Map>()
        .map(
          (e) =>
              CourseAssignmentModel.fromLocalJson(Map<String, dynamic>.from(e)),
        )
        .whereType<CourseAssignmentModel>()
        .toList();
    _sortModels(models);
    return models;
  }

  @override
  Map<String, StudentAssignmentSubmission?> getCachedMySubmissions(
    String courseId,
  ) {
    final decoded = _readEnvelope(courseId);
    if (decoded == null) return const <String, StudentAssignmentSubmission?>{};
    final rawSubs = decoded['mySubmissions'];
    if (rawSubs is! Map) return const <String, StudentAssignmentSubmission?>{};
    final result = <String, StudentAssignmentSubmission?>{};
    for (final entry in rawSubs.entries) {
      final aId = entry.key.toString().trim();
      if (aId.isEmpty) continue;
      final val = entry.value;
      if (val == null) {
        result[aId] = null;
      } else if (val is Map) {
        final model = StudentAssignmentSubmissionModel.fromLocalJson(
          Map<String, dynamic>.from(val),
        );
        result[aId] = model?.toEntity();
      }
    }
    return Map<String, StudentAssignmentSubmission?>.unmodifiable(result);
  }

  @override
  Future<List<CourseAssignmentModel>> replaceAssignments(
    String courseId,
    List<CourseAssignmentModel> models,
  ) async {
    final trimmed = courseId.trim();
    final existing = getCachedAssignments(trimmed);
    final existingById = <String, CourseAssignmentModel>{
      for (final item in existing) item.id: item,
    };
    final existingSubs = Map<String, StudentAssignmentSubmission?>.of(
      getCachedMySubmissions(trimmed),
    );
    final validIds = models.map((m) => m.id).toSet();
    existingSubs.removeWhere((id, _) => !validIds.contains(id));

    final merged = <CourseAssignmentModel>[];
    for (final item in models) {
      final prev = existingById[item.id];
      final canPreserveDetail =
          !item.hasHydratedDetail &&
          prev != null &&
          prev.hasHydratedDetail &&
          prev.attachmentCount == item.attachmentCount &&
          prev.dueDate == item.dueDate &&
          prev.title == item.title;
      if (canPreserveDetail) {
        merged.add(
          item.copyWithModel(
            instructions: FieldUpdate<String?>(prev.instructions),
            latePenaltyPercentagePerDay: FieldUpdate<double?>(
              prev.latePenaltyPercentagePerDay,
            ),
            latePenaltyDurationDays: FieldUpdate<int?>(
              prev.latePenaltyDurationDays,
            ),
            plagiarismRiskThreshold: FieldUpdate<double?>(
              prev.plagiarismRiskThreshold,
            ),
            attachments: FieldUpdate<List<AssignmentAttachment>?>(
              prev.attachments
                  ?.map(
                    (a) => AssignmentAttachmentModel(
                      id: a.id,
                      fileName: a.fileName,
                      fileExtension: a.fileExtension,
                      fileSize: a.fileSize,
                      createdOn: a.createdOn,
                    ),
                  )
                  .toList(growable: false),
            ),
            isPublishedLocally: item.isPublishedLocally,
          ),
        );
      } else {
        merged.add(item);
      }
    }

    _sortModels(merged);
    await _saveEnvelope(trimmed, merged, existingSubs);
    await storageService.setBoxHydrated(_hydrationDomain(trimmed), true);
    return merged;
  }

  @override
  Future<List<CourseAssignmentModel>> upsertAssignment(
    String courseId,
    CourseAssignmentModel model,
  ) async {
    final trimmed = courseId.trim();
    final current = List<CourseAssignmentModel>.of(
      getCachedAssignments(trimmed),
    );
    final idx = current.indexWhere((a) => a.id == model.id);
    if (idx >= 0) {
      current[idx] = model;
    } else {
      current.insert(0, model);
    }
    _sortModels(current);
    await _saveEnvelope(trimmed, current, getCachedMySubmissions(trimmed));
    return current;
  }

  @override
  Future<List<CourseAssignmentModel>> removeAssignment(
    String courseId,
    String assignmentId,
  ) async {
    final trimmed = courseId.trim();
    final current = getCachedAssignments(trimmed)
        .where((a) => a.id != assignmentId)
        .toList();
    final subs = Map<String, StudentAssignmentSubmission?>.of(
      getCachedMySubmissions(trimmed),
    )..remove(assignmentId);
    _sortModels(current);
    await _saveEnvelope(trimmed, current, subs);
    return current;
  }

  @override
  Future<List<CourseAssignmentModel>> adjustSubmissionCount(
    String courseId,
    String assignmentId,
    int delta,
  ) async {
    final trimmed = courseId.trim();
    final current = List<CourseAssignmentModel>.of(
      getCachedAssignments(trimmed),
    );
    final idx = current.indexWhere((a) => a.id == assignmentId);
    if (idx < 0) return current;
    final existing = current[idx];
    final nextCount = (existing.submissionCount + delta).clamp(0, 1 << 30);
    current[idx] = existing.copyWithModel(submissionCount: nextCount);
    await _saveEnvelope(trimmed, current, getCachedMySubmissions(trimmed));
    return current;
  }

  @override
  Future<Map<String, StudentAssignmentSubmission?>> saveMySubmission(
    String courseId,
    String assignmentId,
    StudentAssignmentSubmissionModel? submission,
  ) async {
    final trimmed = courseId.trim();
    final subs = Map<String, StudentAssignmentSubmission?>.of(
      getCachedMySubmissions(trimmed),
    )..[assignmentId.trim()] = submission?.toEntity();
    await _saveEnvelope(trimmed, getCachedAssignments(trimmed), subs);
    return Map<String, StudentAssignmentSubmission?>.unmodifiable(subs);
  }

  @override
  Future<List<CourseAssignmentModel>> markAssignmentPublished(
    String courseId,
    String assignmentId,
  ) async {
    final trimmed = courseId.trim();
    final current = List<CourseAssignmentModel>.of(
      getCachedAssignments(trimmed),
    );
    final idx = current.indexWhere((a) => a.id == assignmentId.trim());
    if (idx < 0) return current;
    if (!current[idx].isPublishedLocally) {
      current[idx] = current[idx].copyWithModel(isPublishedLocally: true);
      await _saveEnvelope(trimmed, current, getCachedMySubmissions(trimmed));
    }
    return current;
  }

  @override
  Future<void> purgeCourseClasswork(String courseId) async {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return;
    await securityPurger.purgeCourseClasswork(trimmed);
    await storageService.setBoxHydrated(_hydrationDomain(trimmed), false);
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
    List<CourseAssignmentModel> items,
    Map<String, StudentAssignmentSubmission?> mySubmissions,
  ) async {
    final box = _box;
    if (box == null || !box.isOpen || courseId.isEmpty) return;
    final encodedSubs = <String, dynamic>{};
    for (final entry in mySubmissions.entries) {
      encodedSubs[entry.key] = entry.value == null
          ? null
          : StudentAssignmentSubmissionModel.fromEntity(entry.value!)
                .toLocalJson();
    }
    final payload = <String, dynamic>{
      '_schemaVersion': currentEnvelopeVersion,
      'courseId': courseId,
      'hydratedAtUtc': DateTime.now().toUtc().toIso8601String(),
      'items': items.map((m) => m.toLocalJson()).toList(growable: false),
      'mySubmissions': encodedSubs,
    };
    await box.put(courseId, jsonEncode(payload));
  }

  void _sortModels(List<CourseAssignmentModel> models) {
    models.sort((a, b) => b.createdOn.compareTo(a.createdOn));
  }
}
