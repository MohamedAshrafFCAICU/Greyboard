import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Monochrome shimmer skeleton matching [MaterialModuleCard] layout.
class ContentSkeletonList extends StatelessWidget {
  final int itemCount;

  const ContentSkeletonList({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        itemCount,
        (index) => Padding(
          padding: EdgeInsets.only(
            bottom: index == itemCount - 1 ? 0 : AppSpacing.md,
          ),
          child: const _ModuleSkeletonCard(),
        ),
      ),
    );
  }
}

class _ModuleSkeletonCard extends StatelessWidget {
  const _ModuleSkeletonCard();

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
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SkeletonBone(
                    width: 180,
                    height: 15,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  const SizedBox(height: 6),
                  SkeletonBone(
                    width: 90,
                    height: 12,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SkeletonBone(
              width: 24,
              height: 24,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
          ],
        ),
      ),
    );
  }
}
