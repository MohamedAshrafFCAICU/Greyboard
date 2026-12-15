import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/media_limits.dart';
import 'video_duration_reader.dart';

/// Semantic error codes produced by [MediaFileValidator.validateImage] before
/// any network upload is attempted (Wave 2 single-image contract).
enum MediaValidationErrorCode {
  unreadable,
  emptyFile,
  disallowedExtension,
  suspiciousFileName,
  fileTooLarge,
  invalidSignature,
}

/// Extended validation error codes for Wave 3 multi-image & video uploads.
enum MultiMediaValidationErrorCode {
  unreadable,
  emptyFile,
  disallowedExtension,
  suspiciousFileName,
  fileTooLarge,
  invalidSignature,
  videoTooLong,
  videoDurationUnknown,
  tooManyImages,
  totalImagesTooLarge,
  totalRequestTooLarge;

  static MultiMediaValidationErrorCode fromImageError(
    MediaValidationErrorCode code,
  ) => switch (code) {
    MediaValidationErrorCode.unreadable =>
      MultiMediaValidationErrorCode.unreadable,
    MediaValidationErrorCode.emptyFile =>
      MultiMediaValidationErrorCode.emptyFile,
    MediaValidationErrorCode.disallowedExtension =>
      MultiMediaValidationErrorCode.disallowedExtension,
    MediaValidationErrorCode.suspiciousFileName =>
      MultiMediaValidationErrorCode.suspiciousFileName,
    MediaValidationErrorCode.fileTooLarge =>
      MultiMediaValidationErrorCode.fileTooLarge,
    MediaValidationErrorCode.invalidSignature =>
      MultiMediaValidationErrorCode.invalidSignature,
  };
}

/// Immutable validation result returned by [MediaFileValidator.validateVideo].
class VideoValidationResult extends Equatable {
  final bool isValid;
  final MultiMediaValidationErrorCode? errorCode;
  final String? detectedMime;
  final String? detectedExtension;
  final int? sizeBytes;
  final String? safeFileName;
  final int? durationSeconds;

  const VideoValidationResult._({
    required this.isValid,
    this.errorCode,
    this.detectedMime,
    this.detectedExtension,
    this.sizeBytes,
    this.safeFileName,
    this.durationSeconds,
  });

  const VideoValidationResult.valid({
    required String detectedMime,
    required String detectedExtension,
    required int sizeBytes,
    required String safeFileName,
    required int durationSeconds,
  }) : this._(
         isValid: true,
         detectedMime: detectedMime,
         detectedExtension: detectedExtension,
         sizeBytes: sizeBytes,
         safeFileName: safeFileName,
         durationSeconds: durationSeconds,
       );

  const VideoValidationResult.invalid(
    MultiMediaValidationErrorCode code, {
    int? sizeBytes,
    int? durationSeconds,
  }) : this._(
         isValid: false,
         errorCode: code,
         sizeBytes: sizeBytes,
         durationSeconds: durationSeconds,
       );

  @override
  List<Object?> get props => [
    isValid,
    errorCode,
    detectedMime,
    detectedExtension,
    sizeBytes,
    safeFileName,
    durationSeconds,
  ];
}

/// Immutable validation result returned by [MediaFileValidator.validateImage].
class MediaValidationResult extends Equatable {
  final bool isValid;
  final MediaValidationErrorCode? errorCode;
  final String? detectedMime;
  final String? detectedExtension;
  final int? sizeBytes;
  final String? safeFileName;

  const MediaValidationResult._({
    required this.isValid,
    this.errorCode,
    this.detectedMime,
    this.detectedExtension,
    this.sizeBytes,
    this.safeFileName,
  });

  const MediaValidationResult.valid({
    required String detectedMime,
    required String detectedExtension,
    required int sizeBytes,
    required String safeFileName,
  }) : this._(
         isValid: true,
         detectedMime: detectedMime,
         detectedExtension: detectedExtension,
         sizeBytes: sizeBytes,
         safeFileName: safeFileName,
       );

  const MediaValidationResult.invalid(
    MediaValidationErrorCode code, {
    int? sizeBytes,
  }) : this._(isValid: false, errorCode: code, sizeBytes: sizeBytes);

  @override
  List<Object?> get props => [
    isValid,
    errorCode,
    detectedMime,
    detectedExtension,
    sizeBytes,
    safeFileName,
  ];
}

/// Immutable validation result returned by [MediaFileValidator.validateAttachment].
class AttachmentValidationResult extends Equatable {
  final bool isValid;
  final MediaValidationErrorCode? errorCode;
  final String? detectedMime;
  final String? detectedExtension;
  final int? sizeBytes;
  final String? safeFileName;

  const AttachmentValidationResult._({
    required this.isValid,
    this.errorCode,
    this.detectedMime,
    this.detectedExtension,
    this.sizeBytes,
    this.safeFileName,
  });

  const AttachmentValidationResult.valid({
    required String detectedMime,
    required String detectedExtension,
    required int sizeBytes,
    required String safeFileName,
  }) : this._(
         isValid: true,
         detectedMime: detectedMime,
         detectedExtension: detectedExtension,
         sizeBytes: sizeBytes,
         safeFileName: safeFileName,
       );

  const AttachmentValidationResult.invalid(
    MediaValidationErrorCode code, {
    int? sizeBytes,
  }) : this._(isValid: false, errorCode: code, sizeBytes: sizeBytes);

  @override
  List<Object?> get props => [
    isValid,
    errorCode,
    detectedMime,
    detectedExtension,
    sizeBytes,
    safeFileName,
  ];
}

/// Classification of downloaded bytes verified by magic signature checks.
enum DownloadedAttachmentKind { pdf, image, text, unsupportedBinary, invalid }

/// Classification of streamed media headers verified by magic signature checks.
enum DownloadedMediaKind { video, audio, invalid }

/// Pure-Dart, `XFile`-based 4-tier image, video, and attachment validator
/// enforcing filename hygiene, extension allowlist, exact byte length bounds,
/// and binary magic signature verification without loading large files into RAM.
class MediaFileValidator {
  const MediaFileValidator._();

  /// Validates [file] in strict cheap-first order:
  /// 1. Filename safety (non-empty, no `\0`, no `..`, no path separators,
  ///    no dangerous inner extension like `.exe.jpg`, and outer extension in
  ///    [MediaLimits.allowedImageExtensions]).
  /// 2. Real byte length (`> 0` and `<= MediaLimits.maxImageBytes`).
  /// 3. First 12 bytes magic signature (rejecting `MZ`, `\x7FELF`, `#!`, and
  ///    requiring JPEG `FF D8 FF`, PNG `89 50 4E 47 0D 0A 1A 0A`, or WebP
  ///    `RIFF....WEBP`).
  ///
  /// The uploaded `detectedMime`, `detectedExtension`, and ASCII
  /// `safeFileName = '${filePrefix}_<epochMs>.<detectedExt>'` always come from
  /// the detected bytes rather than trusting the picked extension.
  static Future<MediaValidationResult> validateImage(
    XFile file, {
    String filePrefix = 'lostfound',
    int maxBytes = MediaLimits.maxImageBytes,
    int Function()? nowEpochMs,
  }) async {
    // 1. Cheap filename & extension check
    final rawName = file.name.isNotEmpty
        ? file.name
        : _extractLeafName(file.path);
    final nameError = _validateFileNameAndExtension(rawName);
    if (nameError != null) {
      return MediaValidationResult.invalid(nameError);
    }

    // 2. Real byte length check
    final int length;
    try {
      length = await file.length();
    } catch (_) {
      return const MediaValidationResult.invalid(
        MediaValidationErrorCode.unreadable,
      );
    }

    if (length <= 0) {
      return const MediaValidationResult.invalid(
        MediaValidationErrorCode.emptyFile,
        sizeBytes: 0,
      );
    }

    if (length > maxBytes) {
      return MediaValidationResult.invalid(
        MediaValidationErrorCode.fileTooLarge,
        sizeBytes: length,
      );
    }

    // 3. Read ONLY the first 12 bytes for magic signature verification
    final Uint8List header;
    try {
      header = await _readHeaderBytes(file, MediaLimits.signatureHeaderBytes);
    } catch (_) {
      return const MediaValidationResult.invalid(
        MediaValidationErrorCode.unreadable,
      );
    }

    if (header.length < 4 || _isExecutableHeader(header)) {
      return MediaValidationResult.invalid(
        MediaValidationErrorCode.invalidSignature,
        sizeBytes: length,
      );
    }

    final detectedExt = _detectImageExtensionFromHeader(header);
    if (detectedExt == null) {
      return MediaValidationResult.invalid(
        MediaValidationErrorCode.invalidSignature,
        sizeBytes: length,
      );
    }

    final detectedMime = MediaLimits.extensionToMimeType[detectedExt]!;
    final epoch = (nowEpochMs ?? () => DateTime.now().millisecondsSinceEpoch)();
    final sanitizedPrefix = filePrefix.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
    final effectivePrefix = sanitizedPrefix.isEmpty
        ? 'lostfound'
        : sanitizedPrefix;
    final safeName = '${effectivePrefix}_$epoch.$detectedExt';

    return MediaValidationResult.valid(
      detectedMime: detectedMime,
      detectedExtension: detectedExt,
      sizeBytes: length,
      safeFileName: safeName,
    );
  }

  /// Validates a video [XFile] in strict cheap-first order:
  /// 1. Filename safety & allowed video extension (`mp4`, `mov`, `webm`).
  /// 2. Byte length (`> 0` and `<= MediaLimits.maxVideoBytes` = `500 MB`).
  /// 3. First 12 bytes magic signature (rejects executables, enforces ISO BMFF
  ///    box at `4..7` for `mp4`/`mov` and EBML `1A 45 DF A3` for `webm`).
  /// 4. Duration check (`<= 120s`) via [durationReader] (or
  ///    [CompositeVideoDurationReader]); fails closed with
  ///    [MultiMediaValidationErrorCode.videoDurationUnknown] if duration cannot
  ///    be determined.
  static Future<VideoValidationResult> validateVideo(
    XFile file, {
    IVideoDurationReader? durationReader,
    String filePrefix = 're_vid',
    int Function()? nowEpochMs,
  }) async {
    final rawName = file.name.isNotEmpty
        ? file.name
        : _extractLeafName(file.path);
    final (nameError, claimedExt) = _validateFileNameAndExtensionWithAllowed(
      rawName,
      MediaLimits.allowedVideoExtensions,
    );
    if (nameError != null || claimedExt == null) {
      return VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.fromImageError(
          nameError ?? MediaValidationErrorCode.disallowedExtension,
        ),
      );
    }

    final int length;
    try {
      length = await file.length();
    } catch (_) {
      return const VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.unreadable,
      );
    }

    if (length <= 0) {
      return const VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.emptyFile,
        sizeBytes: 0,
      );
    }

    if (length > MediaLimits.maxVideoBytes) {
      return VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.fileTooLarge,
        sizeBytes: length,
      );
    }

    final Uint8List header;
    try {
      header = await _readHeaderBytes(file, MediaLimits.signatureHeaderBytes);
    } catch (_) {
      return const VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.unreadable,
      );
    }

    if (header.length < 8 || _isExecutableHeader(header)) {
      return VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.invalidSignature,
        sizeBytes: length,
      );
    }

    final detectedExt = _detectVideoExtensionFromHeader(header, claimedExt);
    if (detectedExt == null) {
      return VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.invalidSignature,
        sizeBytes: length,
      );
    }

    final reader = durationReader ?? const CompositeVideoDurationReader();
    final Duration? duration;
    try {
      duration = await reader.readDuration(file, extensionHint: detectedExt);
    } catch (_) {
      return VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.videoDurationUnknown,
        sizeBytes: length,
      );
    }

    if (duration == null || duration <= Duration.zero) {
      return VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.videoDurationUnknown,
        sizeBytes: length,
      );
    }

    if (duration.inMilliseconds > MediaLimits.maxVideoDurationSeconds * 1000) {
      return VideoValidationResult.invalid(
        MultiMediaValidationErrorCode.videoTooLong,
        sizeBytes: length,
        durationSeconds: (duration.inMilliseconds / 1000.0).ceil(),
      );
    }

    final detectedMime = MediaLimits.videoExtensionToMimeType[detectedExt]!;
    final epoch = (nowEpochMs ?? () => DateTime.now().millisecondsSinceEpoch)();
    final sanitizedPrefix = filePrefix.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
    final effectivePrefix = sanitizedPrefix.isEmpty
        ? 're_vid'
        : sanitizedPrefix;
    final safeName = '${effectivePrefix}_$epoch.$detectedExt';

    return VideoValidationResult.valid(
      detectedMime: detectedMime,
      detectedExtension: detectedExt,
      sizeBytes: length,
      safeFileName: safeName,
      durationSeconds: (duration.inMilliseconds / 1000.0).ceil(),
    );
  }

  /// Validates a general course attachment [XFile] without eagerly loading
  /// the entire file into RAM (reads at most 512 leading header bytes).
  ///
  /// Pass [fileNameOverride] whenever [file] points to a staged temp path on
  /// `dart:io` (because `XFile(path, name: ...)` ignores `name` and derives it
  /// from `path`).
  static Future<AttachmentValidationResult> validateAttachment(
    XFile file, {
    String? fileNameOverride,
    int maxBytes = MediaLimits.maxGeneralFileBytes,
    int Function(String ext)? maxBytesForExtension,
    Set<String> allowedExtensions = MediaLimits.allowedAnnouncementExtensions,
  }) async {
    final overrideName = fileNameOverride?.trim() ?? '';
    final rawName = overrideName.isNotEmpty
        ? _extractLeafName(overrideName)
        : (file.name.isNotEmpty ? file.name : _extractLeafName(file.path));
    final (nameError, claimedExt) = _validateFileNameAndExtensionWithAllowed(
      rawName,
      allowedExtensions,
      dangerousInnerExts: _attachmentDangerousInnerExtensions,
    );
    if (nameError != null || claimedExt == null) {
      return AttachmentValidationResult.invalid(
        nameError ?? MediaValidationErrorCode.disallowedExtension,
      );
    }

    final effectiveMaxBytes = maxBytesForExtension != null
        ? maxBytesForExtension(claimedExt)
        : maxBytes;

    final int length;
    try {
      length = await file.length();
    } catch (_) {
      return const AttachmentValidationResult.invalid(
        MediaValidationErrorCode.unreadable,
      );
    }

    if (length <= 0) {
      return const AttachmentValidationResult.invalid(
        MediaValidationErrorCode.emptyFile,
        sizeBytes: 0,
      );
    }

    if (length > effectiveMaxBytes) {
      return AttachmentValidationResult.invalid(
        MediaValidationErrorCode.fileTooLarge,
        sizeBytes: length,
      );
    }

    final Uint8List header;
    try {
      final headerLen = length < MediaLimits.attachmentValidationHeaderBytes
          ? length
          : MediaLimits.attachmentValidationHeaderBytes;
      header = await _readHeaderBytes(file, headerLen);
    } catch (_) {
      return const AttachmentValidationResult.invalid(
        MediaValidationErrorCode.unreadable,
      );
    }

    if (header.isEmpty || _isExecutableHeader(header)) {
      return AttachmentValidationResult.invalid(
        MediaValidationErrorCode.invalidSignature,
        sizeBytes: length,
      );
    }

    final resolvedExt = _verifyAttachmentSignature(header, claimedExt);
    if (resolvedExt == null) {
      return AttachmentValidationResult.invalid(
        MediaValidationErrorCode.invalidSignature,
        sizeBytes: length,
      );
    }

    final mime =
        MediaLimits.attachmentExtensionToMimeType[resolvedExt] ??
        'application/octet-stream';
    return AttachmentValidationResult.valid(
      detectedMime: mime,
      detectedExtension: resolvedExt,
      sizeBytes: length,
      safeFileName: _sanitizeDisplayFileName(rawName, resolvedExt),
    );
  }

  /// Checks whether [bytes] begin with the `%PDF` magic header (`25 50 44 46`).
  static bool isPdfBytes(Uint8List bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;
  }

  /// Checks whether [bytes] begin with a supported raster image magic header
  /// (JPEG, PNG, GIF, WebP, BMP) while rejecting PDFs, HTML/XML, JSON, and
  /// executable signatures.
  static bool isValidImageBytes(Uint8List bytes) {
    if (bytes.length < 4) return false;
    if (isPdfBytes(bytes) || _isExecutableHeader(bytes)) return false;
    if (bytes[0] == 0x7B || bytes[0] == 0x5B || bytes[0] == 0x3C) {
      return false;
    }
    return _detectPreviewImageExtensionFromHeader(bytes) != null;
  }

  /// Rejects empty responses, executable binaries (`MZ`, `\x7FELF`, `#!`),
  /// and HTML/JSON error payloads disguised as attachments.
  static DownloadedAttachmentKind classifyDownloadedBytes(
    Uint8List bytes, {
    required String fileName,
    String? contentType,
  }) {
    if (bytes.isEmpty || _isExecutableHeader(bytes)) {
      return DownloadedAttachmentKind.invalid;
    }

    final ext = _extractExtension(fileName);
    final lowerMime = (contentType ?? '').trim().toLowerCase();

    if (isPdfBytes(bytes)) {
      return DownloadedAttachmentKind.pdf;
    }
    if (isValidImageBytes(bytes)) {
      return DownloadedAttachmentKind.image;
    }

    // Reject HTML or JSON error pages when expecting a binary/document file.
    final trimmedFirst = _firstNonWhitespaceByte(bytes);
    final expectsJson = ext == 'json' || lowerMime.contains('application/json');
    if (trimmedFirst == 0x3C && ext != 'txt' && ext != 'md') {
      return DownloadedAttachmentKind.invalid;
    }
    if ((trimmedFirst == 0x7B || trimmedFirst == 0x5B) && !expectsJson) {
      // Check if server accidentally returned an ApiResponse error envelope.
      return DownloadedAttachmentKind.invalid;
    }

    if (MediaLimits.previewableTextExtensions.contains(ext) &&
        !bytes.contains(0x00)) {
      return DownloadedAttachmentKind.text;
    }

    if (ext == 'pdf' || MediaLimits.previewableImageExtensions.contains(ext)) {
      // Expected PDF or image, but magic bytes did not match.
      return DownloadedAttachmentKind.invalid;
    }

    return DownloadedAttachmentKind.unsupportedBinary;
  }

  /// Streams at most 512 leading header bytes from [file] (safe up to 500 MB)
  /// and classifies it as video, audio, or invalid via magic-byte checks.
  static Future<DownloadedMediaKind> classifyDownloadedMediaFile(
    XFile file, {
    required String fileName,
    String? contentType,
  }) async {
    final int length;
    try {
      length = await file.length();
    } catch (_) {
      return DownloadedMediaKind.invalid;
    }
    if (length <= 0) return DownloadedMediaKind.invalid;

    final Uint8List header;
    try {
      final headerLen = length < MediaLimits.attachmentValidationHeaderBytes
          ? length
          : MediaLimits.attachmentValidationHeaderBytes;
      header = await _readHeaderBytes(file, headerLen);
    } catch (_) {
      return DownloadedMediaKind.invalid;
    }
    return classifyDownloadedMediaHeader(
      header,
      fileName: fileName,
      contentType: contentType,
    );
  }

  /// Classifies a downloaded media file strictly from its leading [header]
  /// bytes, rejecting executables, HTML/JSON error payloads, and mismatched types.
  static DownloadedMediaKind classifyDownloadedMediaHeader(
    Uint8List header, {
    required String fileName,
    String? contentType,
  }) {
    if (header.isEmpty || _isExecutableHeader(header) || isPdfBytes(header)) {
      return DownloadedMediaKind.invalid;
    }
    final trimmedFirst = _firstNonWhitespaceByte(header);
    if (trimmedFirst == 0x3C || trimmedFirst == 0x7B || trimmedFirst == 0x5B) {
      return DownloadedMediaKind.invalid;
    }

    var ext = _extractExtension(fileName);
    if (ext.isEmpty) {
      ext = _extensionFromMediaContentType(contentType) ?? '';
    }
    if (ext.isEmpty) return DownloadedMediaKind.invalid;

    if (MediaLimits.courseContentVideoExtensions.contains(ext)) {
      final verified = _verifyMediaSignature(header, ext);
      return verified != null
          ? DownloadedMediaKind.video
          : DownloadedMediaKind.invalid;
    }
    if (MediaLimits.courseContentAudioExtensions.contains(ext)) {
      final verified = _verifyMediaSignature(header, ext);
      return verified != null
          ? DownloadedMediaKind.audio
          : DownloadedMediaKind.invalid;
    }
    return DownloadedMediaKind.invalid;
  }

  static String? _extensionFromMediaContentType(String? contentType) {
    final mime = (contentType ?? '').split(';').first.trim().toLowerCase();
    return switch (mime) {
      'video/mp4' => 'mp4',
      'video/quicktime' => 'mov',
      'video/webm' => 'webm',
      'video/x-msvideo' || 'video/avi' => 'avi',
      'video/x-matroska' => 'mkv',
      'audio/mpeg' || 'audio/mp3' => 'mp3',
      'audio/wav' || 'audio/x-wav' || 'audio/wave' => 'wav',
      'audio/aac' || 'audio/x-aac' || 'audio/mp4' => 'aac',
      _ => null,
    };
  }

  static int? _firstNonWhitespaceByte(Uint8List bytes) {
    final limit = bytes.length < 64 ? bytes.length : 64;
    for (var i = 0; i < limit; i++) {
      final b = bytes[i];
      if (b != 0x20 && b != 0x09 && b != 0x0A && b != 0x0D) {
        return b;
      }
    }
    return null;
  }

  static String _extractExtension(String fileName) {
    final clean = _extractLeafName(fileName).trim();
    final dot = clean.lastIndexOf('.');
    if (dot <= 0 || dot >= clean.length - 1) return '';
    return clean.substring(dot + 1).toLowerCase();
  }

  static String _sanitizeDisplayFileName(String rawName, String ext) {
    final leaf = _extractLeafName(rawName).trim();
    final cleaned = leaf.replaceAll(RegExp(r'[\x00-\x1F<>:"/\\|?*]'), '_');
    return cleaned.isEmpty ? 'attachment.$ext' : cleaned;
  }

  static String? _verifyAttachmentSignature(
    Uint8List header,
    String claimedExt,
  ) {
    if (MediaLimits.previewableImageExtensions.contains(claimedExt)) {
      return _detectPreviewImageExtensionFromHeader(header);
    }
    if (claimedExt == 'pdf') {
      return isPdfBytes(header) ? 'pdf' : null;
    }
    if (claimedExt == 'docx' ||
        claimedExt == 'xlsx' ||
        claimedExt == 'pptx' ||
        claimedExt == 'zip') {
      if (header.length >= 4 &&
          header[0] == 0x50 &&
          header[1] == 0x4B &&
          (header[2] == 0x03 || header[2] == 0x05 || header[2] == 0x07)) {
        return claimedExt;
      }
      return null;
    }
    if (claimedExt == 'rar') {
      if (header.length >= 4 &&
          header[0] == 0x52 &&
          header[1] == 0x61 &&
          header[2] == 0x72 &&
          header[3] == 0x21) {
        return 'rar';
      }
      return null;
    }
    if (MediaLimits.previewableTextExtensions.contains(claimedExt)) {
      if (header.contains(0x00)) return null;
      return claimedExt;
    }
    if (MediaLimits.allowedVideoExtensions.contains(claimedExt) ||
        MediaLimits.courseContentVideoExtensions.contains(claimedExt) ||
        MediaLimits.courseContentAudioExtensions.contains(claimedExt)) {
      return _verifyMediaSignature(header, claimedExt);
    }
    return claimedExt;
  }

  static String? _verifyMediaSignature(Uint8List header, String claimedExt) {
    if (MediaLimits.allowedVideoExtensions.contains(claimedExt)) {
      return _detectVideoExtensionFromHeader(header, claimedExt);
    }
    if (claimedExt == 'avi') {
      if (header.length >= 12 &&
          header[0] == 0x52 &&
          header[1] == 0x49 &&
          header[2] == 0x46 &&
          header[3] == 0x46 &&
          header[8] == 0x41 &&
          header[9] == 0x56 &&
          header[10] == 0x49 &&
          header[11] == 0x20) {
        return 'avi';
      }
      return null;
    }
    if (claimedExt == 'mkv') {
      if (header.length >= 4 &&
          header[0] == 0x1A &&
          header[1] == 0x45 &&
          header[2] == 0xDF &&
          header[3] == 0xA3) {
        return 'mkv';
      }
      return null;
    }
    if (claimedExt == 'mp3') {
      final isId3 =
          header.length >= 3 &&
          header[0] == 0x49 &&
          header[1] == 0x44 &&
          header[2] == 0x33;
      final isMpegSync =
          header.length >= 3 &&
          header[0] == 0xFF &&
          (header[1] & 0xE0) == 0xE0 &&
          (header[1] & 0x06) != 0x00 &&
          (header[2] & 0xF0) != 0xF0;
      return (isId3 || isMpegSync) ? 'mp3' : null;
    }
    if (claimedExt == 'wav') {
      if (header.length >= 12 &&
          header[0] == 0x52 &&
          header[1] == 0x49 &&
          header[2] == 0x46 &&
          header[3] == 0x46 &&
          header[8] == 0x57 &&
          header[9] == 0x41 &&
          header[10] == 0x56 &&
          header[11] == 0x45) {
        return 'wav';
      }
      return null;
    }
    if (claimedExt == 'aac') {
      final isAdts =
          header.length >= 2 && header[0] == 0xFF && (header[1] & 0xF0) == 0xF0;
      final isIsoBmff =
          header.length >= 8 &&
          String.fromCharCodes(header.sublist(4, 8)) == 'ftyp';
      return (isAdts || isIsoBmff) ? 'aac' : null;
    }
    return null;
  }

  static String? _detectPreviewImageExtensionFromHeader(Uint8List header) {
    final basic = _detectImageExtensionFromHeader(header);
    if (basic != null) return basic;
    // GIF: 'GIF8'
    if (header.length >= 4 &&
        header[0] == 0x47 &&
        header[1] == 0x49 &&
        header[2] == 0x46 &&
        header[3] == 0x38) {
      return 'gif';
    }
    // BMP: 'BM'
    if (header.length >= 2 && header[0] == 0x42 && header[1] == 0x4D) {
      return 'bmp';
    }
    return null;
  }

  /// Validates an image batch against count (`<= 10`) and total byte budget
  /// (`<= 25 MB`), returning a batch-level error code or `null` when valid.
  static MultiMediaValidationErrorCode? validateImageBatchSizes(
    List<int> imageByteLengths, {
    int maxCount = MediaLimits.maxImagesCount,
    int maxTotalBytes = MediaLimits.maxTotalImagesBytes,
  }) {
    if (imageByteLengths.length > maxCount) {
      return MultiMediaValidationErrorCode.tooManyImages;
    }
    var sum = 0;
    for (final size in imageByteLengths) {
      if (size <= 0) return MultiMediaValidationErrorCode.emptyFile;
      if (size > MediaLimits.maxImageBytes) {
        return MultiMediaValidationErrorCode.fileTooLarge;
      }
      sum += size;
      if (sum > maxTotalBytes) {
        return MultiMediaValidationErrorCode.totalImagesTooLarge;
      }
    }
    return null;
  }

  static String _extractLeafName(String path) {
    if (path.isEmpty) return '';
    final lastSlash = path.lastIndexOf('/');
    final lastBackslash = path.lastIndexOf(r'\');
    final idx = lastSlash > lastBackslash ? lastSlash : lastBackslash;
    return idx >= 0 ? path.substring(idx + 1) : path;
  }

  static MediaValidationErrorCode? _validateFileNameAndExtension(
    String fileName,
  ) {
    return _validateFileNameAndExtensionWithAllowed(
      fileName,
      MediaLimits.allowedImageExtensions,
    ).$1;
  }

  static const Set<String> _attachmentDangerousInnerExtensions = {
    'exe',
    'dll',
    'bat',
    'cmd',
    'sh',
    'ps1',
    'vbs',
    'php',
    'asp',
    'aspx',
    'jsp',
    'pl',
    'cgi',
    'jar',
    'msi',
    'com',
    'scr',
  };

  static (MediaValidationErrorCode?, String?)
  _validateFileNameAndExtensionWithAllowed(
    String fileName,
    Set<String> allowedExtensions, {
    Set<String>? dangerousInnerExts,
  }) {
    final effectiveDangerousInner =
        dangerousInnerExts ?? MediaLimits.dangerousInnerExtensions;
    final trimmed = fileName.trim();
    if (trimmed.isEmpty ||
        trimmed.contains('\x00') ||
        trimmed.contains('..') ||
        trimmed.contains('/') ||
        trimmed.contains(r'\')) {
      return (MediaValidationErrorCode.suspiciousFileName, null);
    }

    final lastDot = trimmed.lastIndexOf('.');
    if (lastDot <= 0 || lastDot == trimmed.length - 1) {
      return (MediaValidationErrorCode.disallowedExtension, null);
    }

    final ext = trimmed.substring(lastDot + 1).toLowerCase();
    final stem = trimmed.substring(0, lastDot);
    if (stem.trim().isEmpty) {
      return (MediaValidationErrorCode.suspiciousFileName, null);
    }

    // Check inner extensions for double-extension spoofing (e.g. photo.exe.jpg)
    final parts = stem.split('.');
    if (parts.length > 1) {
      for (final part in parts.skip(1)) {
        final inner = part.trim().toLowerCase();
        if (effectiveDangerousInner.contains(inner)) {
          return (MediaValidationErrorCode.suspiciousFileName, null);
        }
      }
    }

    if (!allowedExtensions.contains(ext)) {
      return (MediaValidationErrorCode.disallowedExtension, null);
    }

    return (null, ext);
  }

  static Future<Uint8List> _readHeaderBytes(XFile file, int maxBytes) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in file.openRead(0, maxBytes)) {
      builder.add(chunk);
      if (builder.length >= maxBytes) {
        break;
      }
    }
    final bytes = builder.takeBytes();
    if (bytes.length <= maxBytes) {
      return bytes;
    }
    return Uint8List.sublistView(bytes, 0, maxBytes);
  }

  static bool _isExecutableHeader(Uint8List header) {
    // MZ (Windows PE/DOS executable)
    if (header.length >= 2 && header[0] == 0x4D && header[1] == 0x5A) {
      return true;
    }
    // \x7FELF (Linux ELF binary)
    if (header.length >= 4 &&
        header[0] == 0x7F &&
        header[1] == 0x45 &&
        header[2] == 0x4C &&
        header[3] == 0x46) {
      return true;
    }
    // #! (Shell/script shebang)
    if (header.length >= 2 && header[0] == 0x23 && header[1] == 0x21) {
      return true;
    }
    return false;
  }

  static String? _detectImageExtensionFromHeader(Uint8List header) {
    // JPEG: FF D8 FF
    if (header.length >= 3 &&
        header[0] == 0xFF &&
        header[1] == 0xD8 &&
        header[2] == 0xFF) {
      return 'jpg';
    }

    // PNG: 89 50 4E 47 0D 0A 1A 0A
    if (header.length >= 8 &&
        header[0] == 0x89 &&
        header[1] == 0x50 &&
        header[2] == 0x4E &&
        header[3] == 0x47 &&
        header[4] == 0x0D &&
        header[5] == 0x0A &&
        header[6] == 0x1A &&
        header[7] == 0x0A) {
      return 'png';
    }

    // WebP: 'RIFF' at 0..3 and 'WEBP' at 8..11
    if (header.length >= 12 &&
        header[0] == 0x52 && // R
        header[1] == 0x49 && // I
        header[2] == 0x46 && // F
        header[3] == 0x46 && // F
        header[8] == 0x57 && // W
        header[9] == 0x45 && // E
        header[10] == 0x42 && // B
        header[11] == 0x50) {
      // P
      return 'webp';
    }

    return null;
  }

  static const Set<String> _validIsoBmffBoxes = {
    'ftyp',
    'moov',
    'mdat',
    'wide',
    'free',
    'skip',
    'pnot',
  };

  static String? _detectVideoExtensionFromHeader(
    Uint8List header,
    String claimedExt,
  ) {
    if (claimedExt == 'webm') {
      if (header.length >= 4 &&
          header[0] == 0x1A &&
          header[1] == 0x45 &&
          header[2] == 0xDF &&
          header[3] == 0xA3) {
        return 'webm';
      }
      return null;
    }

    if (claimedExt == 'mp4' || claimedExt == 'mov') {
      if (header.length < 8) return null;
      final boxType = String.fromCharCodes(header.sublist(4, 8));
      if (!_validIsoBmffBoxes.contains(boxType)) {
        return null;
      }
      if (boxType == 'ftyp' && header.length >= 12) {
        final majorBrand = String.fromCharCodes(header.sublist(8, 12));
        return majorBrand == 'qt  ' ? 'mov' : 'mp4';
      }
      return claimedExt;
    }

    return null;
  }
}
