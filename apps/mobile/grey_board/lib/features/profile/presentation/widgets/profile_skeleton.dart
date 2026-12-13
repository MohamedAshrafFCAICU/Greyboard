import 'package:material_ui/material_ui.dart';

import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Component-matched shimmer skeleton preserving outer [AppContentCard] borders.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  Widget _buildHeaderCard() {
    return const AppContentCard(
      padding: EdgeInsets.all(AppSpacing.xl),
      child: SkeletonLoader(
        child: Column(
          children: [
            Row(
              children: [
                SkeletonBone(
                  width: 76,
                  height: 76,
                  borderRadius: BorderRadius.all(Radius.circular(38)),
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBone(width: 160, height: 18),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBone(width: 190, height: 13),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBone(width: 84, height: 22),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required int rows}) {
    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SkeletonLoader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBone(width: 150, height: 18),
            const SizedBox(height: AppSpacing.lg),
            for (var i = 0; i < rows; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              const SkeletonBone(width: 90, height: 12),
              const SizedBox(height: AppSpacing.xs),
              const SkeletonBone(height: 16),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final singleColumn = ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppLayout.bottomShellClearance(context),
      ),
      children: [
        _buildHeaderCard(),
        const SizedBox(height: AppSpacing.md),
        _buildSectionCard(rows: 5),
        const SizedBox(height: AppSpacing.md),
        _buildSectionCard(rows: 2),
      ],
    );

    return AdaptiveLayoutManager(
      mobileLayout: (_) => singleColumn,
      tabletLayout: (_) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: singleColumn,
        ),
      ),
      desktopLayout: (_) => SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppLayout.bottomShellClearance(context),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      _buildHeaderCard(),
                      const SizedBox(height: AppSpacing.md),
                      _buildSectionCard(rows: 2),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(flex: 7, child: _buildSectionCard(rows: 5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
