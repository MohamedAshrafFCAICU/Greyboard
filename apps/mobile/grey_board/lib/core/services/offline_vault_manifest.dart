import 'dart:convert';

/// Lightweight encrypted Hive metadata model for one offline-saved item in a
/// course `.gbenc` vault (`offline_vault_index_box` — never stores raw bytes).
class OfflineVaultItemRecord {
  final String itemId;
  final String scope;
  final String fileName;
  final String fileExtension;
  final int originalSizeBytes;
  final int encryptedSizeBytes;
  final String endpointPath;
  final DateTime savedAt;

  const OfflineVaultItemRecord({
    required this.itemId,
    required this.scope,
    required this.fileName,
    required this.fileExtension,
    required this.originalSizeBytes,
    required this.encryptedSizeBytes,
    required this.endpointPath,
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'itemId': itemId,
    'scope': scope,
    'fileName': fileName,
    'fileExtension': fileExtension,
    'originalSizeBytes': originalSizeBytes,
    'encryptedSizeBytes': encryptedSizeBytes,
    'endpointPath': endpointPath,
    'savedAtIso': savedAt.toUtc().toIso8601String(),
  };

  static OfflineVaultItemRecord? fromJson(Map<String, dynamic> json) {
    final itemId = json['itemId']?.toString().trim() ?? '';
    final scope = json['scope']?.toString().trim() ?? '';
    final fileName = json['fileName']?.toString().trim() ?? '';
    if (itemId.isEmpty || scope.isEmpty || fileName.isEmpty) {
      return null;
    }
    return OfflineVaultItemRecord(
      itemId: itemId,
      scope: scope,
      fileName: fileName,
      fileExtension: json['fileExtension']?.toString().trim() ?? '',
      originalSizeBytes: (json['originalSizeBytes'] as num?)?.toInt() ?? 0,
      encryptedSizeBytes: (json['encryptedSizeBytes'] as num?)?.toInt() ?? 0,
      endpointPath: json['endpointPath']?.toString().trim() ?? '',
      savedAt:
          DateTime.tryParse(json['savedAtIso']?.toString() ?? '')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

/// Per-course index stored inside `offline_vault_index_box`.
class OfflineVaultCourseManifest {
  static const int currentSchemaVersion = 1;

  final String courseId;
  final DateTime updatedAt;
  final Set<String> savedTabs;
  final Map<String, OfflineVaultItemRecord> itemsById;
  final Map<String, int> metadataCounts;

  const OfflineVaultCourseManifest({
    required this.courseId,
    required this.updatedAt,
    required this.savedTabs,
    required this.itemsById,
    this.metadataCounts = const <String, int>{},
  });

  int countForScope(String scope) =>
      itemsById.values.where((r) => r.scope == scope).length;

  int metadataCountForScope(String scope) => metadataCounts[scope] ?? 0;

  int get totalOriginalBytes => itemsById.values.fold<int>(
    0,
    (sum, item) => sum + item.originalSizeBytes,
  );

  int get totalEncryptedBytes => itemsById.values.fold<int>(
    0,
    (sum, item) => sum + item.encryptedSizeBytes,
  );

  bool get isEmpty =>
      savedTabs.isEmpty && itemsById.isEmpty && metadataCounts.isEmpty;

  OfflineVaultCourseManifest copyWith({
    DateTime? updatedAt,
    Set<String>? savedTabs,
    Map<String, OfflineVaultItemRecord>? itemsById,
    Map<String, int>? metadataCounts,
  }) => OfflineVaultCourseManifest(
    courseId: courseId,
    updatedAt: updatedAt ?? this.updatedAt,
    savedTabs: savedTabs ?? this.savedTabs,
    itemsById: itemsById ?? this.itemsById,
    metadataCounts: metadataCounts ?? this.metadataCounts,
  );

  String encodeEnvelope() => jsonEncode(<String, dynamic>{
    '_schemaVersion': currentSchemaVersion,
    'courseId': courseId,
    'updatedAtIso': updatedAt.toUtc().toIso8601String(),
    'savedTabs': savedTabs.toList(growable: false),
    'items': <String, dynamic>{
      for (final entry in itemsById.entries) entry.key: entry.value.toJson(),
    },
    if (metadataCounts.isNotEmpty) 'metadataCounts': metadataCounts,
  });

  static OfflineVaultCourseManifest? decodeEnvelope(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      if (decoded['_schemaVersion'] != currentSchemaVersion) return null;
      final courseId = decoded['courseId']?.toString().trim() ?? '';
      if (courseId.isEmpty) return null;

      final savedTabs = <String>{};
      final rawTabs = decoded['savedTabs'];
      if (rawTabs is List) {
        for (final t in rawTabs) {
          final clean = t?.toString().trim() ?? '';
          if (clean.isNotEmpty) savedTabs.add(clean);
        }
      }

      final itemsById = <String, OfflineVaultItemRecord>{};
      final rawItems = decoded['items'];
      if (rawItems is Map) {
        for (final entry in rawItems.entries) {
          if (entry.value is! Map) continue;
          final parsed = OfflineVaultItemRecord.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
          if (parsed != null) {
            itemsById[parsed.itemId] = parsed;
          }
        }
      }

      final metadataCounts = <String, int>{};
      final rawMeta = decoded['metadataCounts'];
      if (rawMeta is Map) {
        for (final entry in rawMeta.entries) {
          final key = entry.key.toString().trim();
          final val = (entry.value as num?)?.toInt();
          if (key.isNotEmpty && val != null && val >= 0) {
            metadataCounts[key] = val;
          }
        }
      }

      return OfflineVaultCourseManifest(
        courseId: courseId,
        updatedAt:
            DateTime.tryParse(decoded['updatedAtIso']?.toString() ?? '')
                ?.toUtc() ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        savedTabs: Set<String>.unmodifiable(savedTabs),
        itemsById: Map<String, OfflineVaultItemRecord>.unmodifiable(itemsById),
        metadataCounts: Map<String, int>.unmodifiable(metadataCounts),
      );
    } catch (_) {
      return null;
    }
  }
}
