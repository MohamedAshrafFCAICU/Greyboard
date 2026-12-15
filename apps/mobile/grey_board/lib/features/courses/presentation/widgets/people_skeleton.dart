import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Monochrome shimmer skeleton matching [PeopleMemberCard] layout.
class PeopleSkeletonList extends StatelessWidget {
  final int itemCount;

  const PeopleSkeletonList({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < itemCount; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          const _PeopleSkeletonCard(),
        ],
      ],
    );
  }
}

class _PeopleSkeletonCard extends StatelessWidget {
  const _PeopleSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SkeletonLoader(
        child: Row(
          children: [
            SkeletonBone(
              width: 44,
              height: 44,
              borderRadius: BorderRadius.circular(22),
            ),
            const SizedBox(width: AppSpacing.md),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SkeletonBone(width: 150, height: 15),
                  SizedBox(height: 6),
                  SkeletonBone(width: 210, height: 12),
                  SizedBox(height: 5),
                  SkeletonBone(width: 96, height: 11),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SkeletonBone(
              width: 68,
              height: 24,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
          ],
        ),
      ),
    );
  }
}
