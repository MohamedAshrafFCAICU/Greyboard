import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/course_cache_security_purger.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/course_material.dart';
import '../../domain/entities/material_module.dart';
import '../../domain/repositories/i_course_content_repository.dart';
import '../models/course_material_model.dart';
import '../models/material_module_model.dart';

abstract class ICourseContentLocalDataSource {
  CourseContentCacheSnapshot? getCachedContentSync(String courseId);

  List<MaterialModuleModel> getCachedModules(String courseId);

  Future<List<MaterialModuleModel>> replaceModules(
    String courseId,
    List<MaterialModuleModel> models,
  );

  Future<List<MaterialModuleModel>> upsertModule(
    String courseId,
    MaterialModuleModel model,
  );

  Future<({List<MaterialModuleModel> modules, List<String> removedMaterialIds})>
  removeModule(String courseId, String moduleId);

  Future<List<MaterialModuleModel>> reorderModules(
    String courseId,
    List<MaterialModuleModel> reordered,
  );

  Future<List<MaterialModuleModel>> appendMaterial(
    String courseId,
    String moduleId,
    CourseMaterialModel material,
  );

  Future<List<MaterialModuleModel>> updateMaterial(
    String courseId,
    String moduleId,
    CourseMaterialModel material,
  );

  Future<List<MaterialModuleModel>> removeMaterial(
    String courseId,
    String moduleId,
    String materialId,
  );

  Future<List<MaterialModuleModel>> reorderMaterials(
    String courseId,
    String moduleId,
    List<CourseMaterialModel> reordered,
  );

  Future<void> purgeCourseContent(String courseId);
}

class CourseContentLocalDataSourceImpl
    implements ICourseContentLocalDataSource {
  static const int currentEnvelopeVersion = 1;

  final StorageService storageService;
  final CourseCacheSecurityPurger securityPurger;

  const CourseContentLocalDataSourceImpl({
    required this.storageService,
    required this.securityPurger,
  });

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.courseContentBox);

  String _hydrationDomain(String courseId) => 'content_${courseId.trim()}';

  @override
  CourseContentCacheSnapshot? getCachedContentSync(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return null;

    final snapshot = readSyncCacheSnapshot<MaterialModule>(
      isReady: () => isScopedBoxReadySync(storageService, () => _box),
      isHydrated: () =>
          safeIsBoxHydrated(storageService, _hydrationDomain(trimmed)),
      readItems: () => List<MaterialModule>.unmodifiable(
        getCachedModules(trimmed).map((m) => m.toEntity()),
      ),
    );
    if (snapshot == null) return null;
    if (!snapshot.isHydrated && snapshot.items.isEmpty) return null;
    return CourseContentCacheSnapshot(
      items: snapshot.items,
      isHydrated: snapshot.isHydrated,
    );
  }

  @override
  List<MaterialModuleModel> getCachedModules(String courseId) {
    final trimmed = courseId.trim();
    if (trimmed.isEmpty) return const <MaterialModuleModel>[];
    final box = _box;
    if (box == null || !box.isOpen) return const <MaterialModuleModel>[];

    final raw = box.get(trimmed);
    if (raw == null || raw.trim().isEmpty) {
      return const <MaterialModuleModel>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <MaterialModuleModel>[];
      if (decoded['_schemaVersion'] != currentEnvelopeVersion) {
        return const <MaterialModuleModel>[];
      }
      final rawItems = decoded['items'];
      if (rawItems is! List) return const <MaterialModuleModel>[];
      final models = rawItems
          .whereType<Map>()
          .map(
            (e) =>
                MaterialModuleModel.fromLocalJson(Map<String, dynamic>.from(e)),
          )
          .whereType<MaterialModuleModel>()
          .toList();
      _sortModules(models);
      return models;
    } catch (_) {
      return const <MaterialModuleModel>[];
    }
  }

  @override
  Future<List<MaterialModuleModel>> replaceModules(
    String courseId,
    List<MaterialModuleModel> models,
  ) async {
    final trimmed = courseId.trim();
    final sorted = List<MaterialModuleModel>.of(models);
    _sortModules(sorted);
    await _saveList(trimmed, sorted);
    await storageService.setBoxHydrated(_hydrationDomain(trimmed), true);
    return sorted;
  }

  @override
  Future<List<MaterialModuleModel>> upsertModule(
    String courseId,
    MaterialModuleModel model,
  ) async {
    final trimmed = courseId.trim();
    final current = List<MaterialModuleModel>.of(getCachedModules(trimmed));
    final idx = current.indexWhere((m) => m.moduleId == model.moduleId);
    if (idx >= 0) {
      final existing = current[idx];
      current[idx] = model.copyWithModel(
        materials: model.materials.isNotEmpty
            ? model.materials
            : existing.materials,
      );
    } else {
      current.add(model);
    }
    _sortModules(current);
    await _saveList(trimmed, current);
    return current;
  }

  @override
  Future<({List<MaterialModuleModel> modules, List<String> removedMaterialIds})>
  removeModule(String courseId, String moduleId) async {
    final trimmed = courseId.trim();
    final current = getCachedModules(trimmed);
    final removedIds = <String>[];
    final remaining = <MaterialModuleModel>[];
    for (final mod in current) {
      if (mod.moduleId == moduleId) {
        for (final mat in mod.materials) {
          if (mat.id.trim().isNotEmpty) removedIds.add(mat.id);
        }
      } else {
        remaining.add(mod);
      }
    }
    _sortModules(remaining);
    await _saveList(trimmed, remaining);
    if (removedIds.isNotEmpty) {
      await securityPurger.purgeMaterials(trimmed, removedIds);
    }
    return (modules: remaining, removedMaterialIds: removedIds);
  }

  @override
  Future<List<MaterialModuleModel>> reorderModules(
    String courseId,
    List<MaterialModuleModel> reordered,
  ) async {
    final trimmed = courseId.trim();
    final existingById = {
      for (final m in getCachedModules(trimmed)) m.moduleId: m,
    };
    final merged = <MaterialModuleModel>[];
    for (final item in reordered) {
      final existing = existingById[item.moduleId];
      merged.add(
        item.copyWithModel(
          materials: item.materials.isNotEmpty
              ? item.materials
              : (existing?.materials ?? const <CourseMaterial>[]),
        ),
      );
    }
    _sortModules(merged);
    await _saveList(trimmed, merged);
    return merged;
  }

  @override
  Future<List<MaterialModuleModel>> appendMaterial(
    String courseId,
    String moduleId,
    CourseMaterialModel material,
  ) async {
    final trimmed = courseId.trim();
    final current = List<MaterialModuleModel>.of(getCachedModules(trimmed));
    final idx = current.indexWhere((m) => m.moduleId == moduleId);
    if (idx < 0) return current;

    final mod = current[idx];
    final nextMaterials = List<CourseMaterial>.of(mod.materials)
      ..removeWhere((m) => m.id == material.id)
      ..add(material)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    current[idx] = mod.copyWithModel(
      materials: List<CourseMaterial>.unmodifiable(nextMaterials),
    );
    await _saveList(trimmed, current);
    return current;
  }

  @override
  Future<List<MaterialModuleModel>> updateMaterial(
    String courseId,
    String moduleId,
    CourseMaterialModel material,
  ) async {
    final trimmed = courseId.trim();
    final current = List<MaterialModuleModel>.of(getCachedModules(trimmed));
    final idx = current.indexWhere((m) => m.moduleId == moduleId);
    if (idx < 0) return current;

    final mod = current[idx];
    final nextMaterials = mod.materials
        .map((m) => m.id == material.id ? material : m)
        .toList(growable: false);
    current[idx] = mod.copyWithModel(
      materials: List<CourseMaterial>.unmodifiable(nextMaterials),
    );
    await _saveList(trimmed, current);
    return current;
  }

  @override
  Future<List<MaterialModuleModel>> removeMaterial(
    String courseId,
    String moduleId,
    String materialId,
  ) async {
    final trimmed = courseId.trim();
    final current = List<MaterialModuleModel>.of(getCachedModules(trimmed));
    final idx = current.indexWhere((m) => m.moduleId == moduleId);
    if (idx >= 0) {
      final mod = current[idx];
      final nextMaterials = mod.materials
          .where((m) => m.id != materialId)
          .toList(growable: false);
      current[idx] = mod.copyWithModel(
        materials: List<CourseMaterial>.unmodifiable(nextMaterials),
      );
      await _saveList(trimmed, current);
    }
    await securityPurger.purgeMaterials(trimmed, [materialId]);
    return current;
  }

  @override
  Future<List<MaterialModuleModel>> reorderMaterials(
    String courseId,
    String moduleId,
    List<CourseMaterialModel> reordered,
  ) async {
    final trimmed = courseId.trim();
    final current = List<MaterialModuleModel>.of(getCachedModules(trimmed));
    final idx = current.indexWhere((m) => m.moduleId == moduleId);
    if (idx < 0) return current;

    final sorted = List<CourseMaterialModel>.of(reordered)
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    current[idx] = current[idx].copyWithModel(
      materials: List<CourseMaterial>.unmodifiable(sorted),
    );
    await _saveList(trimmed, current);
    return current;
  }

  @override
  Future<void> purgeCourseContent(String courseId) async {
    await securityPurger.purgeCourseContent(courseId);
    await storageService.setBoxHydrated(_hydrationDomain(courseId), false);
  }

  Future<void> _saveList(
    String courseId,
    List<MaterialModuleModel> models,
  ) async {
    final box = _box;
    if (box == null || !box.isOpen || courseId.trim().isEmpty) return;
    final payload = jsonEncode({
      '_schemaVersion': currentEnvelopeVersion,
      'items': models.map((m) => m.toLocalJson()).toList(growable: false),
    });
    await box.put(courseId.trim(), payload);
  }

  static void _sortModules(List<MaterialModuleModel> models) {
    models.sort((a, b) {
      final cmp = a.orderIndex.compareTo(b.orderIndex);
      if (cmp != 0) return cmp;
      return a.createdOn.compareTo(b.createdOn);
    });
  }
}
