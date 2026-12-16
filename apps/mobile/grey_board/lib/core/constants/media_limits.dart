/// Centralized media upload & picker constraints shared across feature modules
/// (used by Optional Plug-in F: Validated Multipart Media Upload).
class MediaLimits {
  const MediaLimits._();

  /// Maximum allowed profile picture or course cover size in bytes (`5 MB`).
  static const int maxProfilePictureBytes = 5 * 1024 * 1024;

  /// Maximum allowed single image or audio file size in bytes (`10 MB`).
  static const int maxImageBytes = 10 * 1024 * 1024;

  /// Maximum allowed single audio file size in bytes (`10 MB`).
  static const int maxAudioBytes = 10 * 1024 * 1024;

  /// Maximum allowed quiz question image size in bytes (`20 MB`).
  static const int maxQuizQuestionImageBytes = 20 * 1024 * 1024;

  /// Maximum allowed document file size in bytes (`30 MB`).
  static const int maxDocumentBytes = 30 * 1024 * 1024;

  /// Maximum allowed general attachment/file size in bytes (`50 MB`).
  static const int maxGeneralFileBytes = 50 * 1024 * 1024;

  /// Maximum number of images per multi-image upload request (`10`).
  static const int maxImagesCount = 10;

  /// Maximum combined size of all images per multi-image upload (`50 MB`).
  static const int maxTotalImagesBytes = 50 * 1024 * 1024;

  /// Maximum allowed single video / proctoring recording size in bytes (`500 MB`).
  static const int maxVideoBytes = 500 * 1024 * 1024;

  /// Maximum allowed video duration in seconds (`120s`).
  static const int maxVideoDurationSeconds = 120;

  /// Maximum allowed total multipart request payload size in bytes (`550 MB`).
  static const int maxMultipartRequestBytes = 550 * 1024 * 1024;

  /// Extended timeouts for large multi-media (up to 500 MB) uploads.
  static const Duration multipartRequestSendTimeout = Duration(minutes: 15);
  static const Duration multipartRequestReceiveTimeout = Duration(minutes: 5);

  /// Number of leading header bytes read for binary signature verification.
  static const int signatureHeaderBytes = 12;

  /// Number of leading header bytes read for general attachment validation.
  static const int attachmentValidationHeaderBytes = 512;

  /// Maximum number of attachments per announcement upload request.
  static const int maxAnnouncementAttachmentsCount = 10;

  /// Maximum combined size of newly staged attachments per announcement request (`100 MB`).
  static const int maxAnnouncementBatchBytes = 100 * 1024 * 1024;

  /// Maximum in-memory preview cache entries (`SecureAttachmentService`).
  static const int maxAttachmentMemoryCacheEntries = 20;

  /// Maximum total bytes held in the in-memory preview LRU cache (`48 MB`).
  static const int maxAttachmentMemoryCacheBytes = 48 * 1024 * 1024;

  /// Maximum total bytes kept in the ephemeral disk media preview cache (`750 MB`).
  static const int maxMediaDiskPreviewBytes = 750 * 1024 * 1024;

  /// Maximum number of files kept in the ephemeral disk media preview cache.
  static const int maxMediaDiskPreviewFiles = 12;

  /// Online uncached videos larger than `25 MB` stream via authenticated HTTP `206`.
  static const int onlineVideoRangeStreamThresholdBytes = 25 * 1024 * 1024;

  /// Streaming chunk size (`1 MB`) for `.gbenc` AES-256-GCM encryption/decryption.
  static const int offlineVaultChunkBytes = 1024 * 1024;

  /// Soft warning threshold (`1500 MB`) for encrypted offline course vault storage.
  static const int offlineVaultSoftWarningBytes = 1500 * 1024 * 1024;

  /// Hard cap (`2 GB`) for encrypted offline course vault storage.
  static const int offlineVaultHardLimitBytes = 2 * 1024 * 1024 * 1024;

  /// Picker downscale maximum width in pixels (`ImagePicker.pickImage`).
  static const double pickerMaxWidth = 1920.0;

  /// Picker downscale maximum height in pixels (`ImagePicker.pickImage`).
  static const double pickerMaxHeight = 1920.0;

  /// Picker JPEG compression quality (`0..100`).
  static const int pickerImageQuality = 85;

  /// Allowed lowercase image extensions (without leading dot).
  static const Set<String> allowedImageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  /// Allowed lowercase video extensions (without leading dot).
  static const Set<String> allowedVideoExtensions = {'mp4', 'mov', 'webm'};

  /// Canonical MIME type mapped from a detected lowercase image extension.
  static const Map<String, String> extensionToMimeType = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };

  /// Canonical MIME type mapped from a detected lowercase video extension.
  static const Map<String, String> videoExtensionToMimeType = {
    'mp4': 'video/mp4',
    'mov': 'video/quicktime',
    'webm': 'video/webm',
  };

  /// Allowed lowercase extensions for course announcement attachments
  /// (aligned with backend `FileStorageSettings.AllowedExtensions`).
  static const Set<String> allowedAnnouncementExtensions = {
    'pdf',
    'doc',
    'docx',
    'ppt',
    'pptx',
    'xls',
    'xlsx',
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
    'zip',
    'rar',
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
    'mp4',
    'mov',
    'webm',
    'mp3',
    'wav',
  };

  /// Allowed lowercase extensions for Course Content module materials
  /// (aligned with web `content.component.ts` + backend `AllowedExtensions`).
  static const Set<String> allowedCourseContentExtensions = {
    ...allowedAnnouncementExtensions,
    'aac',
    'avi',
    'mkv',
  };

  static const Set<String> courseContentDocumentExtensions = {
    'pdf',
    'doc',
    'docx',
    'ppt',
    'pptx',
    'xls',
    'xlsx',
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

  static const Set<String> courseContentImageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
  };

  static const Set<String> courseContentAudioExtensions = {'mp3', 'wav', 'aac'};

  static const Set<String> courseContentVideoExtensions = {
    'mp4',
    'mov',
    'webm',
    'avi',
    'mkv',
  };

  static bool isVideoExtension(String rawExtOrName) {
    final ext = _normalizeExtension(rawExtOrName);
    return courseContentVideoExtensions.contains(ext);
  }

  static bool isAudioExtension(String rawExtOrName) {
    final ext = _normalizeExtension(rawExtOrName);
    return courseContentAudioExtensions.contains(ext);
  }

  static bool isAudioVideoExtension(String rawExtOrName) =>
      isVideoExtension(rawExtOrName) || isAudioExtension(rawExtOrName);

  static String _normalizeExtension(String rawExtOrName) {
    final cleaned = rawExtOrName.trim().toLowerCase();
    if (cleaned.contains('.')) {
      return cleaned.split('.').last.trim();
    }
    return cleaned;
  }

  /// Returns the category-specific upload byte cap for a course content file
  /// extension (`30 MB` docs, `10 MB` image/audio, `500 MB` video, `50 MB` archives/other).
  static int maxBytesForCourseContentExtension(String rawExt) {
    final ext = rawExt.trim().toLowerCase().replaceFirst('.', '');
    if (courseContentVideoExtensions.contains(ext)) return maxVideoBytes;
    if (courseContentImageExtensions.contains(ext)) return maxImageBytes;
    if (courseContentAudioExtensions.contains(ext)) return maxAudioBytes;
    if (courseContentDocumentExtensions.contains(ext)) return maxDocumentBytes;
    return maxGeneralFileBytes;
  }

  /// Extensions rendered via the in-app image viewer.
  static const Set<String> previewableImageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'bmp',
  };

  /// Extensions rendered via the in-app monospace text/code viewer.
  static const Set<String> previewableTextExtensions = {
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

  /// Canonical MIME types for announcement attachment extensions.
  static const Map<String, String> attachmentExtensionToMimeType = {
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'txt': 'text/plain',
    'md': 'text/markdown',
    'csv': 'text/csv',
    'json': 'application/json',
    'py': 'text/x-python',
    'java': 'text/x-java-source',
    'cpp': 'text/x-c++src',
    'c': 'text/x-csrc',
    'cs': 'text/plain',
    'js': 'application/javascript',
    'ts': 'text/plain',
    'zip': 'application/zip',
    'rar': 'application/x-rar-compressed',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'bmp': 'image/bmp',
    'mp4': 'video/mp4',
    'mov': 'video/quicktime',
    'webm': 'video/webm',
    'avi': 'video/x-msvideo',
    'mkv': 'video/x-matroska',
    'mp3': 'audio/mpeg',
    'wav': 'audio/wav',
    'aac': 'audio/aac',
  };

  /// Dangerous inner extensions rejected when checking for double-extension
  /// spoofing (e.g., `photo.exe.jpg`, `script.php.png`, `payload.sh.webp`).
  static const Set<String> dangerousInnerExtensions = {
    'exe',
    'dll',
    'bat',
    'cmd',
    'sh',
    'ps1',
    'vbs',
    'js',
    'php',
    'asp',
    'aspx',
    'jsp',
    'py',
    'pl',
    'cgi',
    'jar',
    'msi',
    'com',
    'scr',
  };
}
