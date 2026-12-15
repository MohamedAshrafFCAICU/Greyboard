import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Pure-Dart attachment upload input decoupled from `XFile` and `PlatformFile`.
///
/// Stores [filePath] for memory-safe streaming uploads; [bytes] is supplied only
/// when no local file path exists (e.g. Web or unit tests).
class AttachmentUploadInput extends Equatable {
  final String filePath;
  final String fileName;
  final int sizeBytes;
  final String mimeType;
  final Uint8List? bytes;

  const AttachmentUploadInput({
    required this.filePath,
    required this.fileName,
    required this.sizeBytes,
    required this.mimeType,
    this.bytes,
  });

  @override
  List<Object?> get props => [filePath, fileName, sizeBytes, mimeType, bytes];
}
