import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

class NotificationsSkeletonList extends StatelessWidget {
  final int itemCount;

  const NotificationsSkeletonList({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, _) => AppContentCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: SkeletonLoader(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBone(
                width: 36,
                height: 36,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              const SizedBox(width: AppSpacing.md),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: 140, height: 14),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonBone(height: 12),
                    SizedBox(height: 4),
                    SkeletonBone(width: 190, height: 12),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonBone(width: 96, height: 10),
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
