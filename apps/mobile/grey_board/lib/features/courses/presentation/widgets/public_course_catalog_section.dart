import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../domain/entities/course_summary.dart';
import '../bloc/join_course_state.dart';
import 'public_course_list_tile.dart';

/// Public course catalog list + loading/error/empty states + load-more trigger
/// inside [JoinCourseSheet].
class PublicCourseCatalogSection extends StatelessWidget {
  final JoinCourseState state;
  final VoidCallback onRetry;
  final ValueChanged<CourseSummary> onJoinCourse;
  final VoidCallback onLoadMore;

  const PublicCourseCatalogSection({
    super.key,
    required this.state,
    required this.onRetry,
    required this.onJoinCourse,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    if (state.isLoadingPublic) {
      return Column(
        children: List.generate(
          3,
          (index) => Padding(
            padding: EdgeInsets.only(bottom: index < 2 ? AppSpacing.sm : 0),
            child: const AppContentCard(
              padding: EdgeInsets.all(AppSpacing.md),
              child: SkeletonLoader(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: 180, height: 16),
                    SizedBox(height: 8),
                    SkeletonBone(height: 12),
                    SizedBox(height: 8),
                    SkeletonBone(width: 120, height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (state.publicCatalogError != null && state.publicCourses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: EmptyStateIndicator(
          icon: AppIcons.statusError,
          title: l10n.coursesLoadErrorTitle,
          message: state.publicCatalogError,
          actionText: l10n.retry,
          onAction: onRetry,
        ),
      );
    }

    if (state.publicCourses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: EmptyStateIndicator(
          icon: AppIcons.courses,
          title: l10n.publicCatalogEmpty,
          message: l10n.coursesSearchEmptyMessage,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < state.publicCourses.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          PublicCourseListTile(
            course: state.publicCourses[i],
            isJoining: state.joiningCourseId == state.publicCourses[i].courseId,
            isAnyJoining: state.joiningCourseId != null,
            onJoinTap: () => onJoinCourse(state.publicCourses[i]),
          ),
        ],
        if (state.hasNextPage) ...[
          const SizedBox(height: AppSpacing.md),
          AppActionButton(
            key: const Key('join_public_load_more_button'),
            label: l10n.loadMoreAction,
            variant: AppButtonVariant.outline,
            isLoading: state.isLoadingMorePublic,
            height: 44,
            onPressed: state.isLoadingMorePublic ? null : onLoadMore,
          ),
        ],
      ],
    );
  }
}
