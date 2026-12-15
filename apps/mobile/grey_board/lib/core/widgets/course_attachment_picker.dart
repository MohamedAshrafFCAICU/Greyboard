import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../constants/media_limits.dart';
import '../l10n/l10n_extension.dart';
import '../theme/theme.dart';
import '../utils/media_error_l10n.dart';
import '../utils/media_file_validator.dart';
import '../utils/snackbar_utils.dart';
import 'app_modal_bottom_sheet.dart';

/// Pure-Dart representation of a validated picked attachment file.
///
/// Stores staged [filePath] and [sizeBytes] without eagerly loading large files
/// into RAM. [bytes] is populated only when a platform lacks a local file path
/// (e.g. Web or in-memory test fixtures).
class PickedAttachmentData extends Equatable {
  final String filePath;
  final String fileName;
  final int sizeBytes;
  final String mimeType;
  final String extension;
  final Uint8List? bytes;

  const PickedAttachmentData({
    required this.filePath,
    required this.fileName,
    required this.sizeBytes,
    required this.mimeType,
    required this.extension,
    this.bytes,
  });

  @override
  List<Object?> get props => [
    filePath,
    fileName,
    sizeBytes,
    mimeType,
    extension,
    bytes,
  ];
}

typedef CameraImagePickCallback = Future<XFile?> Function();
typedef GalleryImagesPickCallback = Future<List<XFile>> Function();
typedef DocumentsPickCallback = Future<List<XFile>> Function(
  List<String> allowedExtensions,
);
typedef PlatformDocumentsPickCallback = Future<List<PlatformFile>> Function(
  List<String> allowedExtensions,
);

enum _PickerSourceChoice { camera, gallery, files }

class _CandidateAttachment {
  final XFile? xFile;
  final PlatformFile? platformFile;
  final String displayName;

  const _CandidateAttachment.fromXFile(this.xFile, this.displayName)
    : platformFile = null;

  const _CandidateAttachment.fromPlatformFile(
    this.platformFile,
    this.displayName,
  ) : xFile = null;
}

/// GraphSphere-adapted monochrome multi-file attachment picker using
/// `showAppModalBottomSheet` + `AppBottomSheetSurface`, app-private staging under
/// `greyboard_upload_stage/`, and [MediaFileValidator] header-only checks.
class CourseAttachmentPicker {
  const CourseAttachmentPicker._();

  static const String stageFolderName = 'greyboard_upload_stage';
  static const Uuid _uuid = Uuid();

  /// Deletes temporary files created inside [stageFolderName]. Safe no-op for
  /// paths outside the staging folder or in tests without `path_provider`.
  static Future<void> cleanupStagedFiles(Iterable<String> filePaths) async {
    for (final raw in filePaths) {
      final path = raw.trim();
      if (path.isEmpty || !path.contains(stageFolderName)) continue;
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
  }

  static Future<List<PickedAttachmentData>> show(
    BuildContext context, {
    int remainingSlots = MediaLimits.maxAnnouncementAttachmentsCount,
    int maxSingleFileBytes = MediaLimits.maxGeneralFileBytes,
    int Function(String ext)? maxBytesForExtension,
    Set<String> allowedExtensions = MediaLimits.allowedAnnouncementExtensions,
    bool allowMultiple = true,
    String? limitReachedMessage,
    CameraImagePickCallback? pickFromCamera,
    GalleryImagesPickCallback? pickFromGallery,
    DocumentsPickCallback? pickFiles,
    PlatformDocumentsPickCallback? pickPlatformFiles,
    Future<Directory> Function()? tempDirectoryProvider,
  }) async {
    final effectiveSlots = allowMultiple ? remainingSlots : 1;
    if (effectiveSlots <= 0) {
      SnackBarUtils.showError(
        context,
        limitReachedMessage ??
            context.l10n.announcementAttachmentLimitReached(
              MediaLimits.maxAnnouncementAttachmentsCount,
            ),
      );
      return const <PickedAttachmentData>[];
    }

    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(HapticFeedback.lightImpact());
    if (!context.mounted) return const <PickedAttachmentData>[];

    final choice = await showAppModalBottomSheet<_PickerSourceChoice>(
      context: context,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final l10n = sheetCtx.l10n;
        return AppBottomSheetSurface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l10n.attachmentPickerTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              _PickerOptionTile(
                key: const Key('attachment_picker_camera'),
                icon: AppIcons.camera,
                title: l10n.attachmentPickerTakePhoto,
                subtitle: l10n.attachmentPickerTakePhotoSubtitle,
                onTap: () =>
                    Navigator.of(sheetCtx).pop(_PickerSourceChoice.camera),
              ),
              const Divider(height: 1, indent: 68),
              _PickerOptionTile(
                key: const Key('attachment_picker_gallery'),
                icon: AppIcons.photoLibrary,
                title: l10n.attachmentPickerPhotoLibrary,
                subtitle: l10n.attachmentPickerPhotoLibrarySubtitle,
                onTap: () =>
                    Navigator.of(sheetCtx).pop(_PickerSourceChoice.gallery),
              ),
              const Divider(height: 1, indent: 68),
              _PickerOptionTile(
                key: const Key('attachment_picker_files'),
                icon: AppIcons.attachment,
                title: l10n.attachmentPickerChooseFiles,
                subtitle: l10n.attachmentPickerChooseFilesSubtitle,
                onTap: () =>
                    Navigator.of(sheetCtx).pop(_PickerSourceChoice.files),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        );
      },
    );

    if (choice == null || !context.mounted) {
      return const <PickedAttachmentData>[];
    }

    List<_CandidateAttachment> pickedCandidates;
    try {
      pickedCandidates = switch (choice) {
        _PickerSourceChoice.camera =>
          (await _pickCamera(pickFromCamera))
              .map(
                (x) => _CandidateAttachment.fromXFile(x, _resolveXFileName(x)),
              )
              .toList(growable: false),
        _PickerSourceChoice.gallery =>
          (await _pickGallery(pickFromGallery, allowMultiple: allowMultiple))
              .map(
                (x) => _CandidateAttachment.fromXFile(x, _resolveXFileName(x)),
              )
              .toList(growable: false),
        _PickerSourceChoice.files => await _pickDocuments(
          allowedExtensions.toList(growable: false),
          allowMultiple: allowMultiple,
          pickFiles: pickFiles,
          pickPlatformFiles: pickPlatformFiles,
        ),
      };
    } on MissingPluginException {
      if (context.mounted) {
        SnackBarUtils.showError(
          context,
          context.l10n.attachmentErrorUnreadable,
        );
      }
      return const <PickedAttachmentData>[];
    } on PlatformException catch (e) {
      if (!context.mounted) return const <PickedAttachmentData>[];
      if (e.code == 'camera_access_denied' || e.code == 'photo_access_denied') {
        SnackBarUtils.showError(
          context,
          context.l10n.attachmentPickerPermissionDenied,
        );
      } else {
        SnackBarUtils.showError(
          context,
          context.l10n.attachmentPickerStageFailed,
        );
      }
      return const <PickedAttachmentData>[];
    } catch (_) {
      if (context.mounted) {
        SnackBarUtils.showError(
          context,
          context.l10n.attachmentPickerStageFailed,
        );
      }
      return const <PickedAttachmentData>[];
    }

    if (pickedCandidates.isEmpty || !context.mounted) {
      return const <PickedAttachmentData>[];
    }

    final limited = pickedCandidates
        .take(effectiveSlots)
        .toList(growable: false);
    final validFiles = <PickedAttachmentData>[];
    MediaValidationErrorCode? firstError;
    final dirProvider = tempDirectoryProvider ?? getTemporaryDirectory;

    for (final candidate in limited) {
      final staged = await _prepareAndValidateCandidate(
        candidate,
        maxSingleFileBytes: maxSingleFileBytes,
        maxBytesForExtension: maxBytesForExtension,
        allowedExtensions: allowedExtensions,
        tempDirectoryProvider: dirProvider,
      );
      if (staged.data != null) {
        validFiles.add(staged.data!);
      } else {
        firstError ??= staged.error ?? MediaValidationErrorCode.unreadable;
      }
    }

    if (context.mounted) {
      if (pickedCandidates.length > effectiveSlots && allowMultiple) {
        SnackBarUtils.showInfo(
          context,
          limitReachedMessage ??
              context.l10n.announcementAttachmentLimitReached(
                MediaLimits.maxAnnouncementAttachmentsCount,
              ),
        );
      } else if (firstError != null) {
        SnackBarUtils.showError(
          context,
          context.l10n.attachmentValidationErrorMessage(firstError),
        );
      }
    }

    return List<PickedAttachmentData>.unmodifiable(validFiles);
  }

  static Future<({PickedAttachmentData? data, MediaValidationErrorCode? error})>
  _prepareAndValidateCandidate(
    _CandidateAttachment candidate, {
    required int maxSingleFileBytes,
    int Function(String ext)? maxBytesForExtension,
    required Set<String> allowedExtensions,
    required Future<Directory> Function() tempDirectoryProvider,
  }) async {
    String? createdStagedPath;
    try {
      XFile validationFile;
      final displayName = candidate.displayName;
      Uint8List? memoryBytes;
      final ext = _extractExt(displayName);
      final effectiveMaxBytes = maxBytesForExtension != null && ext.isNotEmpty
          ? maxBytesForExtension(ext)
          : maxSingleFileBytes;

      if (candidate.platformFile != null) {
        final pf = candidate.platformFile!;
        final diskPath = _usableLocalFilePath(pf);
        if (diskPath != null) {
          createdStagedPath = await _copyToStage(
            sourcePath: diskPath,
            preferredName: displayName,
            tempDirectoryProvider: tempDirectoryProvider,
          );
          final effectivePath = createdStagedPath ?? diskPath;
          validationFile = XFile(effectivePath, name: displayName);
        } else {
          createdStagedPath = await _streamPlatformFileToStage(
            pf,
            preferredName: displayName,
            maxBytes: effectiveMaxBytes,
            tempDirectoryProvider: tempDirectoryProvider,
          );
          if (createdStagedPath != null) {
            validationFile = XFile(createdStagedPath, name: displayName);
          } else {
            return (data: null, error: MediaValidationErrorCode.unreadable);
          }
        }
      } else {
        final rawFile = candidate.xFile!;
        final rawPath = rawFile.path.trim();
        if (rawPath.isEmpty) {
          memoryBytes = await rawFile.readAsBytes();
          validationFile = XFile.fromData(
            memoryBytes,
            path: displayName,
            name: displayName,
          );
        } else if (rawPath.startsWith('content://')) {
          createdStagedPath = await _streamXFileToStage(
            rawFile,
            preferredName: displayName,
            maxBytes: effectiveMaxBytes,
            tempDirectoryProvider: tempDirectoryProvider,
          );
          if (createdStagedPath == null) {
            return (data: null, error: MediaValidationErrorCode.unreadable);
          }
          validationFile = XFile(createdStagedPath, name: displayName);
        } else {
          createdStagedPath = await _copyToStage(
            sourcePath: rawPath,
            preferredName: displayName,
            tempDirectoryProvider: tempDirectoryProvider,
          );
          validationFile = XFile(
            createdStagedPath ?? rawPath,
            name: displayName,
          );
        }
      }

      final result = await MediaFileValidator.validateAttachment(
        validationFile,
        fileNameOverride: displayName,
        maxBytes: effectiveMaxBytes,
        maxBytesForExtension: maxBytesForExtension,
        allowedExtensions: allowedExtensions,
      );
      if (!result.isValid) {
        if (createdStagedPath != null) {
          await cleanupStagedFiles([createdStagedPath]);
        }
        return (
          data: null,
          error: result.errorCode ?? MediaValidationErrorCode.unreadable,
        );
      }

      return (
        data: PickedAttachmentData(
          filePath: memoryBytes != null ? '' : validationFile.path,
          fileName: result.safeFileName ?? displayName,
          sizeBytes: result.sizeBytes ?? 0,
          mimeType: result.detectedMime ?? 'application/octet-stream',
          extension: result.detectedExtension ?? '',
          bytes: memoryBytes,
        ),
        error: null,
      );
    } on _StageTooLargeException {
      if (createdStagedPath != null) {
        await cleanupStagedFiles([createdStagedPath]);
      }
      return (data: null, error: MediaValidationErrorCode.fileTooLarge);
    } catch (_) {
      if (createdStagedPath != null) {
        await cleanupStagedFiles([createdStagedPath]);
      }
      return (data: null, error: MediaValidationErrorCode.unreadable);
    }
  }

  static String? _usableLocalFilePath(PlatformFile pf) {
    final rawPath = pf.path?.trim() ?? '';
    if (rawPath.isEmpty || rawPath.startsWith('content://')) {
      return null;
    }
    try {
      final file = File(rawPath);
      return file.existsSync() ? rawPath : null;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _copyToStage({
    required String sourcePath,
    required String preferredName,
    required Future<Directory> Function() tempDirectoryProvider,
  }) async {
    try {
      final src = File(sourcePath);
      if (!await src.exists()) return null;
      final stageFile = await _allocateStageFile(
        preferredName,
        tempDirectoryProvider,
      );
      if (stageFile == null) return null;
      await src.copy(stageFile.path);
      return stageFile.path;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _streamPlatformFileToStage(
    PlatformFile pf, {
    required String preferredName,
    required int maxBytes,
    required Future<Directory> Function() tempDirectoryProvider,
  }) async {
    final stageFile = await _allocateStageFile(
      preferredName,
      tempDirectoryProvider,
    );
    if (stageFile == null) return null;

    var written = 0;
    final sink = stageFile.openWrite();
    try {
      await for (final chunk in pf.readAsByteStream()) {
        written += chunk.length;
        if (written > maxBytes) {
          throw const _StageTooLargeException();
        }
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();
      return stageFile.path;
    } catch (_) {
      try {
        await sink.close();
      } catch (_) {}
      try {
        if (await stageFile.exists()) await stageFile.delete();
      } catch (_) {}
      rethrow;
    }
  }

  static Future<String?> _streamXFileToStage(
    XFile file, {
    required String preferredName,
    required int maxBytes,
    required Future<Directory> Function() tempDirectoryProvider,
  }) async {
    final stageFile = await _allocateStageFile(
      preferredName,
      tempDirectoryProvider,
    );
    if (stageFile == null) return null;

    var written = 0;
    final sink = stageFile.openWrite();
    try {
      await for (final chunk in file.openRead()) {
        written += chunk.length;
        if (written > maxBytes) {
          throw const _StageTooLargeException();
        }
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();
      return stageFile.path;
    } catch (_) {
      try {
        await sink.close();
      } catch (_) {}
      try {
        if (await stageFile.exists()) await stageFile.delete();
      } catch (_) {}
      rethrow;
    }
  }

  static Future<File?> _allocateStageFile(
    String preferredName,
    Future<Directory> Function() tempDirectoryProvider,
  ) async {
    try {
      final tempRoot = await tempDirectoryProvider();
      final sep = Platform.pathSeparator;
      final stageDir = Directory('${tempRoot.path}$sep$stageFolderName');
      if (!await stageDir.exists()) {
        await stageDir.create(recursive: true);
      }
      final leaf = _sanitizeFileName(preferredName);
      return File('${stageDir.path}$sep${_uuid.v4()}_$leaf');
    } catch (_) {
      return null;
    }
  }

  static String _sanitizeFileName(String raw) {
    final leaf = raw.split(RegExp(r'[/\\]')).last.trim();
    final cleaned = leaf.replaceAll(RegExp(r'[\x00-\x1F<>:"/\\|?*]'), '_');
    return cleaned.isEmpty ? 'attachment.bin' : cleaned;
  }

  static String _resolveXFileName(XFile xFile) {
    final candidate = xFile.name.trim();
    if (candidate.isNotEmpty) return candidate;
    return xFile.path.split(RegExp(r'[/\\]')).last.trim();
  }

  static String _resolvePlatformFileName(PlatformFile pf) {
    if (pf.name.trim().isNotEmpty) return pf.name.trim();
    final path = pf.path?.trim() ?? '';
    if (path.isNotEmpty) return path.split(RegExp(r'[/\\]')).last.trim();
    return pf.uri.pathSegments.isNotEmpty ? pf.uri.pathSegments.last : 'file';
  }

  static Future<List<XFile>> _pickCamera(
    CameraImagePickCallback? override,
  ) async {
    if (override != null) {
      final file = await override();
      return file == null ? const <XFile>[] : <XFile>[file];
    }
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.camera,
      maxWidth: MediaLimits.pickerMaxWidth,
      maxHeight: MediaLimits.pickerMaxHeight,
      imageQuality: MediaLimits.pickerImageQuality,
    );
    return picked == null ? const <XFile>[] : <XFile>[picked];
  }

  static String _extractExt(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot >= fileName.length - 1) return '';
    return fileName.substring(dot + 1).trim().toLowerCase();
  }

  static Future<List<XFile>> _pickGallery(
    GalleryImagesPickCallback? override, {
    bool allowMultiple = true,
  }) async {
    if (override != null) {
      return override();
    }
    final picker = ImagePicker();
    if (!allowMultiple) {
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: MediaLimits.pickerMaxWidth,
        maxHeight: MediaLimits.pickerMaxHeight,
        imageQuality: MediaLimits.pickerImageQuality,
      );
      return picked == null ? const <XFile>[] : <XFile>[picked];
    }
    return picker.pickMultiImage(
      maxWidth: MediaLimits.pickerMaxWidth,
      maxHeight: MediaLimits.pickerMaxHeight,
      imageQuality: MediaLimits.pickerImageQuality,
    );
  }

  static Future<List<_CandidateAttachment>> _pickDocuments(
    List<String> allowedExtensions, {
    bool allowMultiple = true,
    DocumentsPickCallback? pickFiles,
    PlatformDocumentsPickCallback? pickPlatformFiles,
  }) async {
    if (pickPlatformFiles != null) {
      final list = await pickPlatformFiles(allowedExtensions);
      return list
          .map(
            (pf) => _CandidateAttachment.fromPlatformFile(
              pf,
              _resolvePlatformFileName(pf),
            ),
          )
          .toList(growable: false);
    }
    if (pickFiles != null) {
      final list = await pickFiles(allowedExtensions);
      return list
          .map((x) => _CandidateAttachment.fromXFile(x, _resolveXFileName(x)))
          .toList(growable: false);
    }
    final picked = allowMultiple
        ? await FilePicker.pickFiles(type: FileType.any)
        : switch (await FilePicker.pickFile(type: FileType.any)) {
            final pf? => <PlatformFile>[pf],
            null => const <PlatformFile>[],
          };
    return picked
        .map(
          (pf) => _CandidateAttachment.fromPlatformFile(
            pf,
            _resolvePlatformFileName(pf),
          ),
        )
        .toList(growable: false);
  }
}

class _StageTooLargeException implements Exception {
  const _StageTooLargeException();
}

class _PickerOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PickerOptionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? 0.55 : 0.75,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 19, color: theme.colorScheme.onSurface),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              AppIcons.chevronForward,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
