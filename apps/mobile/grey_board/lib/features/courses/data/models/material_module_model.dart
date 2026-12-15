import '../../../../core/utils/localized_field_resolver.dart';
import '../../domain/entities/course_material.dart';
import '../../domain/entities/material_module.dart';
import 'course_material_model.dart';

class MaterialModuleModel extends MaterialModule {
  static const int currentSchemaVersion = 1;

  const MaterialModuleModel({
    required super.moduleId,
    required super.courseId,
    required super.name,
    super.description,
    required super.orderIndex,
    required super.createdOn,
    super.materials = const <CourseMaterial>[],
  });

  factory MaterialModuleModel.fromJson(
    Map<String, dynamic> json, {
    required String fallbackCourseId,
    bool isArabic = false,
  }) {
    final rawModuleId =
        (json['moduleId'] ?? json['ModuleId'] ?? json['id'] ?? '')
            .toString()
            .trim();
    final rawCourseId = (json['courseId'] ?? json['CourseId'] ?? '')
        .toString()
        .trim();
    final rawMaterials = json['materials'] ?? json['Materials'];
    final parsedMaterials = <CourseMaterialModel>[];
    if (rawMaterials is List) {
      for (final item in rawMaterials) {
        if (item is! Map) continue;
        final mat = CourseMaterialModel.fromJson(
          Map<String, dynamic>.from(item),
          fallbackModuleId: rawModuleId,
        );
        if (mat.id.isNotEmpty) {
          parsedMaterials.add(mat);
        }
      }
      parsedMaterials.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    }

    final rawDesc = LocalizedFieldResolver.resolve(
      json,
      'description',
      isArabic: isArabic,
    ).trim();

    return MaterialModuleModel(
      moduleId: rawModuleId,
      courseId: rawCourseId.isNotEmpty ? rawCourseId : fallbackCourseId.trim(),
      name: LocalizedFieldResolver.resolve(json, 'name', isArabic: isArabic),
      description: rawDesc.isEmpty ? null : rawDesc,
      orderIndex: _parseInt(json['orderIndex'] ?? json['OrderIndex']),
      createdOn: _parseUtcDate(json['createdOn'] ?? json['CreatedOn']),
      materials: List<CourseMaterial>.unmodifiable(parsedMaterials),
    );
  }

  static MaterialModuleModel? fromLocalJson(Map<String, dynamic> json) {
    if (json['_schemaVersion'] != currentSchemaVersion) return null;
    final moduleId = (json['moduleId'] ?? '').toString().trim();
    final courseId = (json['courseId'] ?? '').toString().trim();
    if (moduleId.isEmpty || courseId.isEmpty) return null;

    final rawMaterials = json['materials'];
    final parsedMaterials = <CourseMaterialModel>[];
    if (rawMaterials is List) {
      for (final item in rawMaterials) {
        if (item is! Map) continue;
        final mat = CourseMaterialModel.fromLocalJson(
          Map<String, dynamic>.from(item),
        );
        if (mat != null) {
          parsedMaterials.add(mat);
        }
      }
      parsedMaterials.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    }

    final rawDesc = json['description']?.toString().trim();
    return MaterialModuleModel(
      moduleId: moduleId,
      courseId: courseId,
      name: (json['name'] ?? '').toString(),
      description: (rawDesc == null || rawDesc.isEmpty) ? null : rawDesc,
      orderIndex: _parseInt(json['orderIndex']),
      createdOn: _parseUtcDate(json['createdOn']),
      materials: List<CourseMaterial>.unmodifiable(parsedMaterials),
    );
  }

  MaterialModuleModel copyWithModel({
    String? name,
    String? description,
    bool clearDescription = false,
    int? orderIndex,
    List<CourseMaterial>? materials,
  }) {
    return MaterialModuleModel(
      moduleId: moduleId,
      courseId: courseId,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
      orderIndex: orderIndex ?? this.orderIndex,
      createdOn: createdOn,
      materials: materials ?? this.materials,
    );
  }

  MaterialModule toEntity() => MaterialModule(
    moduleId: moduleId,
    courseId: courseId,
    name: name,
    description: description,
    orderIndex: orderIndex,
    createdOn: createdOn,
    materials: List<CourseMaterial>.unmodifiable(
      materials.map((m) => m is CourseMaterialModel ? m.toEntity() : m),
    ),
  );

  Map<String, dynamic> toLocalJson() => {
    '_schemaVersion': currentSchemaVersion,
    'moduleId': moduleId,
    'courseId': courseId,
    'name': name,
    'description': description,
    'orderIndex': orderIndex,
    'createdOn': createdOn.toUtc().toIso8601String(),
    'materials': materials
        .map(
          (m) => m is CourseMaterialModel
              ? m.toLocalJson()
              : CourseMaterialModel.fromEntity(m).toLocalJson(),
        )
        .toList(growable: false),
  };

  static int _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  static DateTime _parseUtcDate(dynamic raw) {
    final s = raw?.toString().trim() ?? '';
    if (s.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final hasTz =
        s.endsWith('Z') ||
        s.endsWith('z') ||
        RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(s);
    final normalized = hasTz ? s : '${s}Z';
    return DateTime.tryParse(normalized)?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}
