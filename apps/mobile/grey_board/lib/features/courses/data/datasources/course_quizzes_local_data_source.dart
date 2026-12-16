import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/course_quiz.dart';
import '../../domain/repositories/i_course_quizzes_repository.dart';
import '../models/course_quiz_model.dart';

abstract class ICourseQuizzesLocalDataSource {
  CourseQuizzesCacheSnapshot? getCachedQuizzesSync(String courseId);

  List<CourseQuizModel> getCachedQuizzes(String courseId);

  Future<List<CourseQuizModel>> replaceQuizzes(
    String courseId,
    List<CourseQuizModel> models,
  );

  Future<List<CourseQuizModel>> removeQuiz(String courseId, String quizId);

  Future<List<CourseQuizModel>> markQuizPublished(
    String courseId,
    String quizId,
  );

  Future<List<CourseQuizModel>> markQuizSubmitted(
    String courseId,
    String quizId,
  );

  Future<void> clearHydrationFlag(String courseId);

  Future<void> purgeCourseClasswork(String courseId);
}

/// Encrypted Hive (`quizzes_box`) cache storing strictly safe [CourseQuiz]
/// list metadata per `courseId`.
class CourseQuizzesLocalDataSourceImpl
    implements ICourseQuizzesLocalDataSource {
  static const int currentEnvelopeVersion = 1;

  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CourseQuizzesLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box => storageService.getUserBox(StorageKeys.quizzesBox);

  String _hydrationDomain(String courseId) => 'quizzes_${courseId.trim()}';

  @override
  CourseQuizzesCacheSnapshot? getCachedQuizzesSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;

    final snapshot = readSyncCacheSnapshot<CourseQuiz>(
      isReady: () => isScopedBoxReadySync(storageService, () => _box),
      isHydrated: () =>
          safeIsBoxHydrated(storageService, _hydrationDomain(trimmed)),
      readItems: () => List<CourseQuiz>.unmodifiable(
        getCachedQuizzes(trimmed).map((m) => m.toEntity()),
      ),
    );
    if (snapshot == null) return null;
    if (!snapshot.isHydrated && snapshot.items.isEmpty) {
      return null;
    }
    return CourseQuizzesCacheSnapshot(
      quizzes: snapshot.items,
      isHydrated: snapshot.isHydrated,
    );
  }

  @override
  List<CourseQuizModel> getCachedQuizzes(String courseId) {
    final decoded = _readEnvelope(courseId);
    if (decoded == null) return const <CourseQuizModel>[];
    final rawItems = decoded['items'];
    if (rawItems is! List) return const <CourseQuizModel>[];
    final models = rawItems
        .whereType<Map>()
        .map((e) => CourseQuizModel.fromLocalJson(Map<String, dynamic>.from(e)))
        .whereType<CourseQuizModel>()
        .toList();
    _sortModels(models);
    return models;
  }

  @override
  Future<List<CourseQuizModel>> replaceQuizzes(
    String courseId,
    List<CourseQuizModel> models,
  ) async {
    final trimmed = courseId.trim();
    final sorted = List<CourseQuizModel>.of(models);
    _sortModels(sorted);
    await _saveEnvelope(trimmed, sorted);
    await storageService.setBoxHydrated(_hydrationDomain(trimmed), true);
    return sorted;
  }

  @override
  Future<List<CourseQuizModel>> removeQuiz(
    String courseId,
    String quizId,
  ) async {
    final trimmed = courseId.trim();
    final current = getCachedQuizzes(trimmed)
        .where((q) => q.id != quizId.trim())
        .toList();
    _sortModels(current);
    await _saveEnvelope(trimmed, current);
    return current;
  }

  @override
  Future<List<CourseQuizModel>> markQuizPublished(
    String courseId,
    String quizId,
  ) async {
    final trimmed = courseId.trim();
    final current = List<CourseQuizModel>.of(getCachedQuizzes(trimmed));
    final idx = current.indexWhere((q) => q.id == quizId.trim());
    if (idx < 0) return current;
    if (!current[idx].isPublished) {
      current[idx] = current[idx].copyWithModel(isPublished: true);
      await _saveEnvelope(trimmed, current);
    }
    return current;
  }

  @override
  Future<List<CourseQuizModel>> markQuizSubmitted(
    String courseId,
    String quizId,
  ) async {
    final trimmed = courseId.trim();
    final current = List<CourseQuizModel>.of(getCachedQuizzes(trimmed));
    final idx = current.indexWhere((q) => q.id == quizId.trim());
    if (idx < 0) return current;
    final item = current[idx];
    if (item.submissionStatus != QuizSubmissionStatus.submitted ||
        item.displayStatus != QuizDisplayStatus.completed) {
      current[idx] = item.copyWithModel(
        submissionStatus: const FieldUpdate<QuizSubmissionStatus?>(
          QuizSubmissionStatus.submitted,
        ),
        displayStatus: const FieldUpdate<QuizDisplayStatus?>(
          QuizDisplayStatus.completed,
        ),
      );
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
    List<CourseQuizModel> items,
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

  void _sortModels(List<CourseQuizModel> models) {
    models.sort((a, b) => b.createdOn.compareTo(a.createdOn));
  }
}
