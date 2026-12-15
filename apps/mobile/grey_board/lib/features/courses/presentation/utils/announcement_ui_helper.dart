import 'package:material_ui/material_ui.dart' show IconData;

import '../../../../core/constants/media_limits.dart';
import '../../../../core/theme/app_icons.dart';
import '../../domain/entities/announcement_comment.dart';
import '../../domain/entities/course_announcement.dart';
import '../../domain/entities/course_detail.dart';

/// Pure presentation helpers, validation bounds, and permission checks for
/// Course Announcements & Threaded Comments.
class AnnouncementUiHelper {
  const AnnouncementUiHelper._();

  static const int maxTitleLength = 256;
  static const int maxContentLength = 10000;
  static const int maxCommentLength = 2000;

  static bool canManageAnnouncements(CourseDetail course) =>
      !course.isArchived && course.isInstructorOrCreator;

  static bool canComment(
    CourseDetail course,
    CourseAnnouncement announcement,
  ) => !course.isArchived && announcement.allowComments;

  static bool canEditComment(
    CourseDetail course,
    AnnouncementComment comment,
    String currentUserId,
  ) =>
      !course.isArchived &&
      currentUserId.trim().isNotEmpty &&
      comment.userId.trim() == currentUserId.trim();

  static bool canDeleteComment(
    CourseDetail course,
    AnnouncementComment comment,
    String currentUserId,
  ) =>
      !course.isArchived &&
      (canEditComment(course, comment, currentUserId) ||
          course.isInstructorOrCreator);

  static bool canPinComment(CourseDetail course) =>
      !course.isArchived && course.isInstructorOrCreator;

  static IconData fileIcon(String fileNameOrExtension) {
    final normalized = fileNameOrExtension.trim().toLowerCase();
    final ext = normalized.contains('.')
        ? normalized.split('.').last
        : normalized.replaceFirst('.', '');
    if (ext == 'pdf') return AppIcons.filePdf;
    if (MediaLimits.isVideoExtension(ext)) return AppIcons.fileVideo;
    if (MediaLimits.isAudioExtension(ext)) return AppIcons.fileAudio;
    if (const {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'}.contains(ext)) {
      return AppIcons.fileImage;
    }
    if (const {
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
      'doc',
      'docx',
      'ppt',
      'pptx',
      'xls',
      'xlsx',
    }.contains(ext)) {
      return AppIcons.fileText;
    }
    if (const {'zip', 'rar'}.contains(ext)) return AppIcons.fileArchive;
    return AppIcons.fileGeneric;
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '\u2066$bytes B\u2069';
    if (bytes < 1024 * 1024) {
      return '\u2066${(bytes / 1024).toStringAsFixed(1)} KB\u2069';
    }
    return '\u2066${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB\u2069';
  }
}
