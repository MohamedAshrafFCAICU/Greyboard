import 'package:equatable/equatable.dart';

/// Pure-Dart metadata entity for an announcement attachment (`AnnouncementAttachmentResponse`).
class AnnouncementAttachment extends Equatable {
  final String id;
  final String fileName;
  final String fileExtension;
  final int fileSize;
  final DateTime createdOn;

  const AnnouncementAttachment({
    required this.id,
    required this.fileName,
    required this.fileExtension,
    required this.fileSize,
    required this.createdOn,
  });

  @override
  List<Object?> get props => [id, fileName, fileExtension, fileSize, createdOn];
}
