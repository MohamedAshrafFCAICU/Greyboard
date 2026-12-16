import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../domain/entities/quiz_submission.dart';
import '../utils/cheating_report_parser.dart';

/// Strictly Tier-1 RAM-only auth-gated Violation Captures gallery.
class CheatingViolationCapturesSection extends StatelessWidget {
  final List<ViolationCaptureItem> captures;
  final bool isLoadingCaptures;
  final Map<String, Uint8List> captureBytesByFileName;
  final Set<String> loadingCaptureFiles;
  final Set<String> failedCaptureFiles;
  final void Function(String title, Uint8List bytes) onPreviewCapture;

  const CheatingViolationCapturesSection({
    super.key,
    required this.captures,
    required this.isLoadingCaptures,
    required this.captureBytesByFileName,
    required this.loadingCaptureFiles,
    required this.failedCaptureFiles,
    required this.onPreviewCapture,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final thumbCacheWidth = (180 * dpr).round().clamp(180, 720);

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(AppIcons.camera, size: 18),
              const SizedBox(width: AppSpacing.xs + 2),
              Expanded(
                child: Text(
                  l10n.classworkQuizViolationCapturesTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (isLoadingCaptures)
            const SkeletonLoader(
              child: Row(
                children: [
                  Expanded(child: SkeletonBone(height: 110)),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(child: SkeletonBone(height: 110)),
                ],
              ),
            )
          else if (captures.isEmpty)
            Text(
              l10n.classworkQuizNoViolationCaptures,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: captures.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.sm,
                mainAxisSpacing: AppSpacing.sm,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (context, index) {
                final cap = captures[index];
                final bytes = captureBytesByFileName[cap.fileName];
                final isLoading = loadingCaptureFiles.contains(cap.fileName);
                final isFailed = failedCaptureFiles.contains(cap.fileName);
                final label = CheatingReportParser.formatLabel(
                  cap.violationType,
                );

                return Container(
                  key: Key('violation_capture_tile_${cap.fileName}'),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: bytes != null
                            ? InkWell(
                                onTap: () => onPreviewCapture(label, bytes),
                                child: Image.memory(
                                  bytes,
                                  fit: BoxFit.cover,
                                  cacheWidth: thumbCacheWidth,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Icon(
                                      AppIcons.statusError,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              )
                            : isLoading
                            ? const SkeletonLoader(
                                child: SkeletonBone(
                                  height: double.infinity,
                                  width: double.infinity,
                                ),
                              )
                            : Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.xs),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isFailed
                                            ? AppIcons.statusError
                                            : AppIcons.fileImage,
                                        size: 22,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                      if (isFailed) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          l10n.classworkQuizCaptureLoadFailed,
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs + 2,
                          vertical: AppSpacing.xs,
                        ),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// Component-matched skeleton displayed during cold AI proctoring fetch.
class CheatingReportSkeleton extends StatelessWidget {
  const CheatingReportSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('cheating_report_skeleton'),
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
                SkeletonBone(height: 14, width: 140),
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
