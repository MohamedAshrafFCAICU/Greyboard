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
