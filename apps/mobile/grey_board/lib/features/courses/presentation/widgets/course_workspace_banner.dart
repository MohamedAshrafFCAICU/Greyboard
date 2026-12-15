import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_enums.dart';
import '../utils/course_ui_helper.dart';

/// Monochrome collapsible hero banner for [CourseWorkspaceScreen].
class CourseWorkspaceBanner extends StatelessWidget {
  final CourseDetail course;
  final MediaUrlResolver? mediaUrlResolver;
  final bool compact;
  final Widget? offlineAction;

  const CourseWorkspaceBanner({
    super.key,
    required this.course,
    this.mediaUrlResolver,
    this.compact = false,
    this.offlineAction,
  });

  Future<void> _copyJoinCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    await HapticFeedback.lightImpact();
    if (context.mounted) {
      SnackBarUtils.showSuccess(context, context.l10n.copiedToast);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isDark = theme.brightness == Brightness.dark;
    final resolver = mediaUrlResolver ?? const MediaUrlResolver();
    final resolvedCoverUrl = resolver.resolve(course.coverImageUrl);

    final hasCode =
        course.courseCode != null && course.courseCode!.trim().isNotEmpty;
    final hasDescription =
        course.description != null && course.description!.trim().isNotEmpty;
    final showJoinCode =
        course.isInstructorOrCreator && course.generatedCode.trim().isNotEmpty;
    final showStudentId =
        course.userRole == CourseUserRole.student &&
        course.studentIdInCourse != null &&
        course.studentIdInCourse!.trim().isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppContentCard(
          key: const Key('course_workspace_banner_card'),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: compact ? 136 : 168,
                child: _BannerCoverBackdrop(
                  resolvedCoverUrl: resolvedCoverUrl,
                  isDark: isDark,
                  course: course,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            course.courseName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppStatusBadge(
                          label: CourseUiHelper.localizedRoleLabel(
                            course.userRole,
                            l10n,
                          ),
                          variant: CourseUiHelper.roleBadgeVariant(
                            course.userRole,
                          ),
                        ),
                        if (offlineAction != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          offlineAction!,
                        ],
                      ],
                    ),
                    if (hasCode) ...[
                      const SizedBox(height: 4),
                      Text(
                        '\u2066${course.courseCode!.trim()}\u2069',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontFamily: 'JetBrainsMono',
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (hasDescription) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        course.description!.trim(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MetadataChip(
                          icon: AppIcons.students,
                          label: l10n.courseStudentsCount(
                            course.numberOfStudentsEnrolled,
                          ),
                        ),
                        _MetadataChip(
                          icon: course.visibility == CourseVisibility.public
                              ? AppIcons.visibilityPublic
                              : AppIcons.visibilityPrivate,
                          label: course.visibility == CourseVisibility.public
                              ? l10n.visibilityPublic
                              : l10n.visibilityPrivate,
                        ),
                        if (showJoinCode)
                          _MetadataChip(
                            key: const Key('workspace_join_code_chip'),
                            icon: AppIcons.key,
                            label: l10n.courseJoinCodeChipLabel(
                              course.generatedCode,
                            ),
                            trailingIcon: AppIcons.copy,
                            onTap: () =>
                                _copyJoinCode(context, course.generatedCode),
                          ),
                        if (showStudentId)
                          _MetadataChip(
                            key: const Key('workspace_student_id_chip'),
                            icon: AppIcons.badge,
                            label: l10n.courseStudentIdChipLabel(
                              course.studentIdInCourse!.trim(),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (course.isArchived) ...[
          const SizedBox(height: AppSpacing.sm),
          AppContentCard(
            key: const Key('course_workspace_archived_notice'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              children: [
                Icon(
                  AppIcons.archivedFill,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.courseArchivedReadOnlyBanner,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BannerCoverBackdrop extends StatelessWidget {
  final String? resolvedCoverUrl;
  final bool isDark;
  final CourseDetail course;

  const _BannerCoverBackdrop({
    required this.resolvedCoverUrl,
    required this.isDark,
    required this.course,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final l10n = context.l10n;

    final gradientStart = isOled
        ? AppColors.oledSurface
        : (isDark
              ? theme.colorScheme.surfaceContainerHighest
              : const Color(0xFFECEFF3));
    final gradientEnd = isOled
        ? const Color(0xFF1A1A20)
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : const Color(0xFFDDE2E9));

    final silhouette = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [gradientStart, gradientEnd],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        AppIcons.coursesFill,
        size: 42,
        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.36),
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        silhouette,
        if (resolvedCoverUrl != null)
          LayoutBuilder(
            builder: (context, constraints) {
              final dpr = MediaQuery.devicePixelRatioOf(context);
              final maxWidth =
                  constraints.maxWidth.isFinite && constraints.maxWidth > 0
                  ? constraints.maxWidth
                  : 400.0;
              final cacheWidth = (maxWidth * dpr).round().clamp(320, 1440);
              final cacheHeight = (cacheWidth / 2.2).round().clamp(140, 720);
              return Image.network(
                resolvedCoverUrl!,
                fit: BoxFit.cover,
                cacheWidth: cacheWidth,
                cacheHeight: cacheHeight,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded) return child;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    child: child,
                  );
                },
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              );
            },
          ),
        // Subtle monochrome bottom scrim for badge legibility.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.24),
                ],
              ),
            ),
          ),
        ),
        if (course.isArchived)
          PositionedDirectional(
            top: AppSpacing.sm,
            end: AppSpacing.sm,
            child: AppStatusBadge(
              label: l10n.courseStatusArchived,
              icon: AppIcons.archivedFill,
              variant: AppStatusBadgeVariant.neutral,
            ),
          ),
      ],
    );
  }
}

class _MetadataChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final IconData? trailingIcon;
  final VoidCallback? onTap;

  const _MetadataChip({
    super.key,
    required this.icon,
    required this.label,
    this.trailingIcon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final bg = isOled
        ? AppColors.oledSurface
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55);

    final content = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: 6),
            Icon(trailingIcon, size: 13, color: theme.colorScheme.primary),
          ],
        ],
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: content,
      ),
    );
  }
}
