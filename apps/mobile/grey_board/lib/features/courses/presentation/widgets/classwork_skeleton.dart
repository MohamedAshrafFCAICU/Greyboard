import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Component-matched shimmer skeleton for the Course Classwork assignments list.
class ClassworkSkeletonList extends StatelessWidget {
  final int itemCount;

  const ClassworkSkeletonList({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < itemCount; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          const _AssignmentSkeletonCard(),
        ],
      ],
    );
  }
}

class _AssignmentSkeletonCard extends StatelessWidget {
  const _AssignmentSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SkeletonLoader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(child: SkeletonBone(height: 18, width: 190)),
                const SizedBox(width: AppSpacing.sm),
                SkeletonBone(
                  height: 22,
                  width: 64,
                  borderRadius: BorderRadius.circular(12),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Row(
              children: [
                SkeletonBone(height: 14, width: 150),
                SizedBox(width: AppSpacing.md),
                SkeletonBone(height: 14, width: 70),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                SkeletonBone(
                  height: 22,
                  width: 88,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: AppSpacing.xs),
                SkeletonBone(
                  height: 22,
                  width: 74,
                  borderRadius: BorderRadius.circular(12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
