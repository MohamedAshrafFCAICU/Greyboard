import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../domain/entities/course_summary.dart';

/// Monochrome card row representing a discoverable public course inside
/// [PublicCourseCatalogSection].
class PublicCourseListTile extends StatelessWidget {
  final CourseSummary course;
  final bool isJoining;
  final bool isAnyJoining;
  final VoidCallback onJoinTap;

  const PublicCourseListTile({
    super.key,
    required this.course,
    required this.isJoining,
    required this.isAnyJoining,
    required this.onJoinTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final hasCode =
        course.courseCode != null && course.courseCode!.trim().isNotEmpty;
    final hasDesc =
        course.description != null && course.description!.trim().isNotEmpty;

    return AnimatedOpacity(
      opacity: isJoining ? 0.65 : 1.0,
      duration: const Duration(milliseconds: 160),
      child: IgnorePointer(
        ignoring: isJoining,
        child: AppContentCard(
          key: ValueKey('public_course_item_${course.courseId}'),
          padding: const EdgeInsets.all(AppSpacing.md),
          onTap: isAnyJoining ? null : onJoinTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      course.courseName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (hasCode) ...[
                      const SizedBox(height: 2),
                      Text(
                        '\u2066${course.courseCode!.trim()}\u2069',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: 'JetBrainsMono',
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (hasDesc) ...[
                      const SizedBox(height: 4),
                      Text(
                        course.description!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      '${l10n.courseStudentsCount(course.numberOfStudentsEnrolled)} • ${course.creatorName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppActionButton(
                key: ValueKey('public_course_join_btn_${course.courseId}'),
                label: l10n.joinButtonAction,
                isLoading: isJoining,
                isFullWidth: false,
                height: 38,
                variant: AppButtonVariant.secondary,
                onPressed: isAnyJoining ? null : onJoinTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
