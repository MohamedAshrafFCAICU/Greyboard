import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_popup_menu.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_summary.dart';
import '../utils/course_ui_helper.dart';

/// Monochrome course card with `2.2:1` cover banner, 0ms silhouette fallback,
/// DPR-bounded network image decoding, role/archived badge, and metadata footer.
class CourseCard extends StatelessWidget {
  final CourseSummary course;
  final VoidCallback? onTap;
  final MediaUrlResolver? mediaUrlResolver;
  final VoidCallback? onUnarchive;
  final bool isBusy;

  const CourseCard({
    super.key,
    required this.course,
    this.onTap,
    this.mediaUrlResolver,
    this.onUnarchive,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final isDark = theme.brightness == Brightness.dark;
    final resolver = mediaUrlResolver ?? const MediaUrlResolver();

    final resolvedCoverUrl = resolver.resolve(course.coverImageUrl);
    final hasDescription =
        course.description != null && course.description!.trim().isNotEmpty;
    final hasCode =
        course.courseCode != null && course.courseCode!.trim().isNotEmpty;

    Widget? statusBadge;
    if (course.isArchived) {
      statusBadge = AppStatusBadge(
        label: l10n.courseStatusArchived,
        icon: AppIcons.archivedFill,
        variant: AppStatusBadgeVariant.neutral,
      );
    } else if (course.userRole != null) {
      statusBadge = AppStatusBadge(
        label: CourseUiHelper.localizedRoleLabel(course.userRole!, l10n),
        variant: CourseUiHelper.roleBadgeVariant(course.userRole!),
      );
    }

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          key: ValueKey('course_card_${course.courseId}'),
          padding: EdgeInsets.zero,
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 2.2,
                child: _CourseCoverBanner(
                  resolvedCoverUrl: resolvedCoverUrl,
                  isDark: isDark,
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
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (statusBadge != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          statusBadge,
                        ],
                        if (onUnarchive != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          AppPopupMenu<String>(
                            tooltip: l10n.courseUnarchiveAction,
                            showTriggerBackground: false,
                            items: [
                              AppPopupMenuItem<String>(
                                itemKey: Key(
                                  'archived_course_unarchive_${course.courseId}',
                                ),
                                value: 'unarchive',
                                label: l10n.courseUnarchiveAction,
                                icon: AppIcons.unarchive,
                              ),
                            ],
                            onSelected: (value) {
                              if (value == 'unarchive') {
                                onUnarchive?.call();
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                    if (hasCode) ...[
                      const SizedBox(height: 4),
                      Text(
                        '\u2066${course.courseCode!.trim()}\u2069',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontFamily: 'JetBrainsMono',
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (hasDescription) ...[
                      const SizedBox(height: AppSpacing.xs + 2),
                      Text(
                        course.description!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Divider(
                      height: 1,
                      color: theme.dividerColor.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    Row(
                      children: [
                        Icon(
                          AppIcons.students,
                          size: 15,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.courseStudentsCount(
                            course.numberOfStudentsEnrolled,
                          ),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (course.creatorName.trim().isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              '•',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              course.creatorName.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ] else
                          const Spacer(),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          AppIcons.chevronForward,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CourseCoverBanner extends StatelessWidget {
  final String? resolvedCoverUrl;
  final bool isDark;

  const _CourseCoverBanner({
    required this.resolvedCoverUrl,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;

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
        size: 36,
        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.42),
      ),
    );

    if (resolvedCoverUrl == null) {
      return silhouette;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final maxWidth =
            constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : 360.0;
        final cacheWidth = (maxWidth * dpr).round().clamp(256, 1440);
        final cacheHeight = (cacheWidth / 2.2).round().clamp(120, 720);

        return Stack(
          fit: StackFit.expand,
          children: [
            silhouette,
            Image.network(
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
            ),
          ],
        );
      },
    );
  }
}
