import 'package:material_ui/material_ui.dart';

import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_responsive_grid.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Component-matched shimmer skeleton preserving outer card borders outside
/// [SkeletonLoader] (Rule 8).
class CourseCardSkeleton extends StatelessWidget {
  const CourseCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppContentCard(
      padding: EdgeInsets.zero,
      child: SkeletonLoader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 2.2,
              child: SkeletonBone(borderRadius: BorderRadius.zero),
            ),
            Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(child: SkeletonBone(height: 18)),
                      SizedBox(width: AppSpacing.md),
                      SkeletonBone(width: 68, height: 22),
                    ],
                  ),
                  SizedBox(height: 8),
                  SkeletonBone(width: 90, height: 13),
                  SizedBox(height: 10),
                  SkeletonBone(height: 13),
                  SizedBox(height: 6),
                  SkeletonBone(width: 210, height: 13),
                  SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      SkeletonBone(width: 80, height: 12),
                      SizedBox(width: AppSpacing.sm),
                      SkeletonBone(width: 110, height: 12),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CoursesGridSkeleton extends StatelessWidget {
  final int itemCount;

  const CoursesGridSkeleton({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    final bottomClearance = AppLayout.bottomShellClearance(context);

    return AdaptiveLayoutManager(
      mobileLayout: (_) => ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          bottomClearance,
        ),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, _) => const CourseCardSkeleton(),
      ),
      tabletLayout: (_) => AppResponsiveGridBuilder(
        itemCount: itemCount,
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          bottomClearance,
        ),
        itemBuilder: (_, _) => const CourseCardSkeleton(),
      ),
      desktopLayout: (_) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: AppResponsiveGridBuilder(
            itemCount: itemCount,
            maxCrossAxisExtent: 380,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              bottomClearance,
            ),
            itemBuilder: (_, _) => const CourseCardSkeleton(),
          ),
        ),
      ),
    );
  }
}
