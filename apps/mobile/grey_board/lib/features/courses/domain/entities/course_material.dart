import 'package:equatable/equatable.dart';

/// Pure-Dart domain entity representing a single uploaded course material
/// inside a [MaterialModule] (`CourseMaterialResponse`).
class CourseMaterial extends Equatable {
  static const Set<String> _audioVideoExtensions = {
    'mp4',
    'mov',
    'webm',
    'avi',
    'mkv',
    'mp3',
    'wav',
    'aac',
  };

  static const Set<String> _step4APreviewExtensions = {
    'pdf',
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
    'txt',
    'md',
    'csv',
    'json',
    'py',
    'java',
    'cpp',
    'c',
    'cs',
    'js',
    'ts',
  };

  final String id;
  final String moduleId;
  final String fileName;
  final String filePath;
  final String fileExtension;
  final int fileSize;
  final int orderIndex;
  final DateTime createdOn;
  final bool preventRecording;

  const CourseMaterial({
    required this.id,
    required this.moduleId,
    required this.fileName,
    required this.filePath,
    required this.fileExtension,
    required this.fileSize,
    required this.orderIndex,
    required this.createdOn,
    this.preventRecording = false,
  });

  /// Lowercase extension without a leading dot (falls back to [fileName]).
  String get normalizedExtension {
    final cleaned = fileExtension.trim().toLowerCase().replaceFirst('.', '');
    if (cleaned.isNotEmpty) return cleaned;
    final dot = fileName.lastIndexOf('.');
    if (dot >= 0 && dot < fileName.length - 1) {
      return fileName.substring(dot + 1).trim().toLowerCase();
    }
    return '';
  }

  /// True for audio/video formats reserved for Step 4B's restricted media player.
  bool get isAudioVideo => _audioVideoExtensions.contains(normalizedExtension);

  /// True when the material can be safely viewed in-app via `SecureAttachmentViewerScreen`.
  bool get supportsStep4AInAppPreview =>
      _step4APreviewExtensions.contains(normalizedExtension);

  @override
  List<Object?> get props => [
    id,
    moduleId,
    fileName,
    filePath,
    fileExtension,
    fileSize,
    orderIndex,
    createdOn,
    preventRecording,
  ];
}
