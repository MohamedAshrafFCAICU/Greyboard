import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';

/// Component-matched shimmer skeleton aligned with compact [ClassworkSegmentPills]
/// and clean 2-line [AssignmentCard] proportions.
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
                const Expanded(child: SkeletonBone(height: 18, width: 180)),
                const SizedBox(width: AppSpacing.md),
                SkeletonBone(
                  height: 16,
                  width: 52,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs + 4),
            const SkeletonBone(height: 13, width: 220),
          ],
        ),
      ),
    );
  }
}

/// Component-matched skeleton for [PlagiarismReportSheet] matching the risk
/// gauge card, override row, and structured match cards.
class PlagiarismReportSkeleton extends StatelessWidget {
  const PlagiarismReportSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('plagiarism_report_skeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SkeletonLoader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SkeletonBone(height: 14, width: 110),
                    SkeletonBone(
                      height: 22,
                      width: 64,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                SkeletonBone(
                  height: 8,
                  width: double.infinity,
                  borderRadius: BorderRadius.circular(6),
                ),
                const SizedBox(height: AppSpacing.md),
                const Row(
                  children: [
                    Expanded(child: SkeletonBone(height: 30)),
                    SizedBox(width: AppSpacing.md),
                    Expanded(child: SkeletonBone(height: 30)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SkeletonLoader(
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SkeletonBone(height: 14, width: 140),
                      SizedBox(height: 6),
                      SkeletonBone(height: 12, width: 96),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                SkeletonBone(
                  height: 28,
                  width: 48,
                  borderRadius: BorderRadius.circular(14),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const AppContentCard(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SkeletonLoader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SkeletonBone(height: 14, width: 130),
                SizedBox(height: AppSpacing.sm),
                SkeletonBone(height: 12, width: double.infinity),
                SizedBox(height: AppSpacing.xs),
                SkeletonBone(height: 12, width: 200),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact tonal shimmer placeholders matching `_SubmissionFileStrip` rows in
/// [SubmissionDetailAttachmentsSection].
class SubmissionAttachmentsSkeleton extends StatelessWidget {
  const SubmissionAttachmentsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = theme.isOled
        ? AppColors.oledCard
        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.42);

    return Column(
      key: const Key('submission_attachments_skeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 2; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 4,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: const SkeletonLoader(
              child: Row(
                children: [
                  SkeletonBone(height: 18, width: 18),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SkeletonBone(height: 12, width: 160),
                        SizedBox(height: 4),
                        SkeletonBone(height: 10, width: 64),
                      ],
                    ),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  SkeletonBone(height: 18, width: 18),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
