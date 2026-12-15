import '../../domain/entities/announcement_attachment.dart';

class AnnouncementAttachmentModel extends AnnouncementAttachment {
  const AnnouncementAttachmentModel({
    required super.id,
    required super.fileName,
    required super.fileExtension,
    required super.fileSize,
    required super.createdOn,
  });

  factory AnnouncementAttachmentModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementAttachmentModel(
      id: (json['id'] ?? json['Id'] ?? '').toString().trim(),
      fileName: (json['fileName'] ?? json['FileName'] ?? '').toString(),
      fileExtension: (json['fileExtension'] ?? json['FileExtension'] ?? '')
          .toString(),
      fileSize: _parseInt(json['fileSize'] ?? json['FileSize']),
      createdOn: _parseUtcDate(
        json['createdOn'] ??
            json['CreatedOn'] ??
            json['uploadedOn'] ??
            json['UploadedOn'],
      ),
    );
  }

  static AnnouncementAttachmentModel? fromLocalJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString().trim();
    if (id.isEmpty) return null;
    return AnnouncementAttachmentModel(
      id: id,
      fileName: (json['fileName'] ?? '').toString(),
      fileExtension: (json['fileExtension'] ?? '').toString(),
      fileSize: _parseInt(json['fileSize']),
      createdOn: _parseUtcDate(json['createdOn']),
    );
  }

  Map<String, dynamic> toLocalJson() => <String, dynamic>{
    'id': id,
    'fileName': fileName,
    'fileExtension': fileExtension,
    'fileSize': fileSize,
    'createdOn': createdOn.toUtc().toIso8601String(),
  };

  AnnouncementAttachment toEntity() => AnnouncementAttachment(
    id: id,
    fileName: fileName,
    fileExtension: fileExtension,
    fileSize: fileSize,
    createdOn: createdOn,
  );

  static int _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '') ?? 0;
  }

  static DateTime _parseUtcDate(dynamic raw) {
    if (raw is DateTime) return raw.toUtc();
    final str = raw?.toString().trim() ?? '';
    if (str.isEmpty) {
      return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    }
    final hasZone =
        str.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(str);
    final normalized = hasZone ? str : '${str}Z';
    return DateTime.tryParse(normalized)?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}
