import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/media_limits.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/utils/media_error_l10n.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/course_content_state.dart';

/// Shared UI helpers for the Course Content tab (`ContentTabSliver` & sheets).
class ContentUiHelper {
  const ContentUiHelper._();

  static const int moduleNameMaxLength = 256;
  static const int moduleDescriptionMaxLength = 1000;

  static bool canManageContent(CourseDetail course) =>
      course.isInstructorOrCreator && !course.isArchived;

  static IconData iconForFile({required String fileName, String? mimeType}) {
    final trimmed = fileName.trim();
    if (trimmed.contains('.')) {
      final icon = iconForExtension(trimmed.split('.').last);
      if (icon != AppIcons.fileGeneric) return icon;
    }
    final mime = (mimeType ?? '').split(';').first.trim().toLowerCase();
    if (mime == 'application/pdf') return AppIcons.filePdf;
    if (mime.startsWith('video/')) return AppIcons.fileVideo;
    if (mime.startsWith('audio/')) return AppIcons.fileAudio;
    if (mime.startsWith('image/')) return AppIcons.fileImage;
    if (mime.startsWith('text/')) return AppIcons.fileText;
    return AppIcons.fileGeneric;
  }

  static IconData iconForExtension(String rawExt) {
    final ext = rawExt.trim().toLowerCase().replaceFirst('.', '');
    if (ext == 'pdf') return AppIcons.filePdf;
    if (MediaLimits.courseContentImageExtensions.contains(ext)) {
      return AppIcons.fileImage;
    }
    if (MediaLimits.courseContentVideoExtensions.contains(ext)) {
      return AppIcons.fileVideo;
    }
    if (MediaLimits.courseContentAudioExtensions.contains(ext)) {
      return AppIcons.fileAudio;
    }
    if (ext == 'zip' || ext == 'rar') return AppIcons.fileArchive;
    if (MediaLimits.courseContentDocumentExtensions.contains(ext)) {
      return AppIcons.fileText;
    }
    return AppIcons.fileGeneric;
  }

  static String formatFileSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
      return '\u2066$mb MB\u2069';
    }
    if (bytes >= 1024) {
      final kb = (bytes / 1024).round();
      return '\u2066$kb KB\u2069';
    }
    return '\u2066$bytes B\u2069';
  }

  static String? mutationSuccessToast(
    CourseContentMutationType? mutation,
    AppLocalizations l10n,
  ) {
    if (mutation == null) return null;
    return switch (mutation) {
      CourseContentMutationType.moduleCreated => l10n.contentModuleCreatedToast,
      CourseContentMutationType.moduleUpdated => l10n.contentModuleUpdatedToast,
      CourseContentMutationType.moduleDeleted => l10n.contentModuleDeletedToast,
      CourseContentMutationType.materialUploaded =>
        l10n.contentMaterialUploadedToast,
      CourseContentMutationType.materialRestrictionsUpdated =>
        l10n.contentRestrictionsUpdatedToast,
      CourseContentMutationType.materialDeleted =>
        l10n.contentMaterialDeletedToast,
    };
  }

  static String resolveActionError(
    CourseContentState state,
    AppLocalizations l10n,
  ) {
    if (state.mediaErrorCode != null) {
      return l10n.attachmentInputErrorMessage(state.mediaErrorCode!);
    }
    if (state.reorderErrorType == CourseContentReorderErrorType.modules) {
      return l10n.contentReorderModulesError;
    }
    if (state.reorderErrorType == CourseContentReorderErrorType.materials) {
      return l10n.contentReorderMaterialsError;
    }
    final mappedRestriction = l10n.courseRestrictionErrorMessage(
      state.actionErrorCode,
    );
    if (mappedRestriction != null) return mappedRestriction;
    final raw = state.actionError?.trim() ?? '';
    return raw.isNotEmpty ? raw : l10n.unexpectedError;
  }

  /// Returns a reordered list of IDs by swapping item at [index] with
  /// [index + delta] (`delta` is `-1` for move up, `+1` for move down).
  static List<String>? swapIds(List<String> ids, int index, int delta) {
    final target = index + delta;
    if (index < 0 ||
        index >= ids.length ||
        target < 0 ||
        target >= ids.length) {
      return null;
    }
    final next = List<String>.of(ids);
    final item = next.removeAt(index);
    next.insert(target, item);
    return List<String>.unmodifiable(next);
  }
}
