import 'package:material_ui/material_ui.dart';

import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Component-matched monochrome shimmer skeleton for [CourseWorkspaceScreen].
class CourseWorkspaceSkeleton extends StatelessWidget {
  const CourseWorkspaceSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final pillRadius = BorderRadius.circular(999);
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppLayout.subScreenBottomClearance(context),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppContentCard(
                padding: EdgeInsets.zero,
                child: SkeletonLoader(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SkeletonBone(
                        height: 156,
                        width: double.infinity,
                        borderRadius: BorderRadius.zero,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SkeletonBone(width: 220, height: 22),
                            const SizedBox(height: AppSpacing.xs),
                            const SkeletonBone(width: 90, height: 14),
                            const SizedBox(height: AppSpacing.md),
                            const SkeletonBone(
                              width: double.infinity,
                              height: 14,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            const SkeletonBone(width: 240, height: 14),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                SkeletonBone(
                                  width: 100,
                                  height: 28,
                                  borderRadius: pillRadius,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                SkeletonBone(
                                  width: 90,
                                  height: 28,
                                  borderRadius: pillRadius,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SkeletonLoader(
                child: Row(
                  children: [
                    SkeletonBone(
                      width: 112,
                      height: 38,
                      borderRadius: pillRadius,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    SkeletonBone(
                      width: 98,
                      height: 38,
                      borderRadius: pillRadius,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    SkeletonBone(
                      width: 92,
                      height: 38,
                      borderRadius: pillRadius,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const AppContentCard(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: SkeletonLoader(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBone(width: 160, height: 18),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBone(width: double.infinity, height: 14),
                      SizedBox(height: AppSpacing.xs),
                      SkeletonBone(width: 210, height: 14),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
