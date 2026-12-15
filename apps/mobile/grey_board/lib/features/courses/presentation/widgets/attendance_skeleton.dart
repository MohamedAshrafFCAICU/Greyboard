import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Monochrome shimmer skeleton matching attendance topic/record cards.
class AttendanceSkeletonList extends StatelessWidget {
  final int itemCount;

  const AttendanceSkeletonList({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < itemCount; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          const _AttendanceSkeletonCard(),
        ],
      ],
    );
  }
}

class _AttendanceSkeletonCard extends StatelessWidget {
  const _AttendanceSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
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
                mainAxisSize: MainAxisSize.min,
                children: [
                  SkeletonBone(width: 165, height: 15),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      SkeletonBone(width: 82, height: 20),
                      SizedBox(width: 8),
                      SkeletonBone(width: 62, height: 20),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SkeletonBone(
              width: 28,
              height: 28,
              borderRadius: BorderRadius.circular(14),
            ),
          ],
        ),
      ),
    );
  }
}
