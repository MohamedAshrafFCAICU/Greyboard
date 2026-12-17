import '../../domain/entities/course_material.dart';

class CourseMaterialModel extends CourseMaterial {
  static const int currentSchemaVersion = 1;

  const CourseMaterialModel({
    required super.id,
    required super.moduleId,
    required super.fileName,
    required super.filePath,
    required super.fileExtension,
    required super.fileSize,
    required super.orderIndex,
    required super.createdOn,
    super.isDownloadable = false,
    super.isScreenProtected = false,
  });

  factory CourseMaterialModel.fromJson(
    Map<String, dynamic> json, {
    String fallbackModuleId = '',
  }) {
    final rawModuleId = (json['moduleId'] ?? json['ModuleId'] ?? '')
        .toString()
        .trim();
    return CourseMaterialModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      moduleId: rawModuleId.isNotEmpty ? rawModuleId : fallbackModuleId.trim(),
      fileName: (json['fileName'] ?? json['FileName'] ?? '').toString(),
      filePath: (json['filePath'] ?? json['FilePath'] ?? '').toString(),
      fileExtension: (json['fileExtension'] ?? json['FileExtension'] ?? '')
          .toString(),
      fileSize: _parseInt(json['fileSize'] ?? json['FileSize']),
      orderIndex: _parseInt(json['orderIndex'] ?? json['OrderIndex']),
      createdOn: _parseUtcDate(json['createdOn'] ?? json['CreatedOn']),
      isDownloadable: _parseBool(
        json['isDownloadable'] ?? json['IsDownloadable'],
      ),
      isScreenProtected: _parseBool(
        json['isScreenProtected'] ??
            json['IsScreenProtected'] ??
            json['preventRecording'] ??
            json['PreventRecording'],
      ),
    );
  }

  static CourseMaterialModel? fromLocalJson(Map<String, dynamic> json) {
    if (json['_schemaVersion'] != currentSchemaVersion) return null;
    final id = (json['id'] ?? '').toString().trim();
    final moduleId = (json['moduleId'] ?? '').toString().trim();
    if (id.isEmpty || moduleId.isEmpty) return null;
    return CourseMaterialModel(
      id: id,
      moduleId: moduleId,
      fileName: (json['fileName'] ?? '').toString(),
      filePath: (json['filePath'] ?? '').toString(),
      fileExtension: (json['fileExtension'] ?? '').toString(),
      fileSize: _parseInt(json['fileSize']),
      orderIndex: _parseInt(json['orderIndex']),
      createdOn: _parseUtcDate(json['createdOn']),
      isDownloadable: _parseBool(json['isDownloadable']),
      isScreenProtected: _parseBool(
        json['isScreenProtected'] ?? json['preventRecording'],
      ),
    );
  }

  factory CourseMaterialModel.fromEntity(CourseMaterial entity) {
    return CourseMaterialModel(
      id: entity.id,
      moduleId: entity.moduleId,
      fileName: entity.fileName,
      filePath: entity.filePath,
      fileExtension: entity.fileExtension,
      fileSize: entity.fileSize,
      orderIndex: entity.orderIndex,
      createdOn: entity.createdOn,
      isDownloadable: entity.isDownloadable,
      isScreenProtected: entity.isScreenProtected,
    );
  }

  CourseMaterial toEntity() => CourseMaterial(
    id: id,
    moduleId: moduleId,
    fileName: fileName,
    filePath: filePath,
    fileExtension: fileExtension,
    fileSize: fileSize,
    orderIndex: orderIndex,
    createdOn: createdOn,
    isDownloadable: isDownloadable,
    isScreenProtected: isScreenProtected,
  );

  Map<String, dynamic> toLocalJson() => {
    '_schemaVersion': currentSchemaVersion,
    'id': id,
    'moduleId': moduleId,
    'fileName': fileName,
    'filePath': filePath,
    'fileExtension': fileExtension,
    'fileSize': fileSize,
    'orderIndex': orderIndex,
    'createdOn': createdOn.toUtc().toIso8601String(),
    'isDownloadable': isDownloadable,
    'isScreenProtected': isScreenProtected,
  };

  static bool _parseBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      return lower == 'true' || lower == '1';
    }
    return false;
  }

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
