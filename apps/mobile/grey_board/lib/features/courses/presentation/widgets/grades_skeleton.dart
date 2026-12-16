import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Monochrome shimmer skeleton matching Course Grades summary and list cards.
class GradesSkeletonList extends StatelessWidget {
  final int itemCount;

  const GradesSkeletonList({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SkeletonLoader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SkeletonBone(width: 110, height: 14),
                    const Spacer(),
                    SkeletonBone(
                      width: 64,
                      height: 24,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                const SkeletonBone(width: 150, height: 24),
                const SizedBox(height: AppSpacing.xs),
                const SkeletonBone(width: 120, height: 12),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < itemCount; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          AppContentCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SkeletonLoader(
              child: Row(
                children: [
                  SkeletonBone(
                    width: 36,
                    height: 36,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBone(width: 160, height: 14),
                        SizedBox(height: AppSpacing.xs),
                        SkeletonBone(width: 96, height: 11),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SkeletonBone(
                    width: 56,
                    height: 22,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
