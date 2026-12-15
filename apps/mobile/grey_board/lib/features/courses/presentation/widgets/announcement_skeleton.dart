import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Component-matched monochrome shimmer skeleton for announcement feed cards.
class AnnouncementCardSkeleton extends StatelessWidget {
  const AnnouncementCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppContentCard(
      child: SkeletonLoader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: SkeletonBone(height: 18)),
                SizedBox(width: AppSpacing.md),
                SkeletonBone(width: 24, height: 24),
              ],
            ),
            SizedBox(height: AppSpacing.xs + 2),
            Row(
              children: [
                SkeletonBone(width: 110, height: 12),
                SizedBox(width: AppSpacing.sm),
                SkeletonBone(width: 68, height: 12),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            SkeletonBone(height: 13),
            SizedBox(height: 6),
            SkeletonBone(width: 220, height: 13),
          ],
        ),
      ),
    );
  }
}

class AnnouncementSkeletonList extends StatelessWidget {
  final int itemCount;

  const AnnouncementSkeletonList({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < itemCount; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          const AnnouncementCardSkeleton(),
        ],
      ],
    );
  }
}

/// Component-matched shimmer skeleton for threaded comment rows.
class CommentSkeletonList extends StatelessWidget {
  final int itemCount;

  const CommentSkeletonList({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < itemCount; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          const SkeletonLoader(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBone(
                  width: 32,
                  height: 32,
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBone(width: 130, height: 13),
                      SizedBox(height: 6),
                      SkeletonBone(height: 12),
                      SizedBox(height: 4),
                      SkeletonBone(width: 180, height: 12),
                    ],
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
