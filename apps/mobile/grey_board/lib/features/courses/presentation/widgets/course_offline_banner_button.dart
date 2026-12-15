import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../bloc/course_offline_vault_cubit.dart';
import '../bloc/course_offline_vault_state.dart';

/// Compact monochrome pill rendered in [CourseWorkspaceBanner.offlineAction]
/// showing live download state (`Offline`, `\u2066X%\u2069`, or `Saved`).
class CourseOfflineBannerButton extends StatelessWidget {
  final CourseOfflineVaultCubit cubit;
  final VoidCallback onPressed;

  const CourseOfflineBannerButton({
    super.key,
    required this.cubit,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final cs = theme.colorScheme;

    return BlocBuilder<CourseOfflineVaultCubit, CourseOfflineVaultState>(
      bloc: cubit,
      builder: (context, state) {
        final isDownloading = state.isDownloading;
        final isSaved = state.isSaved;

        final Color bgColor;
        final Color fgColor;
        final Color borderColor;
        final Widget leading;
        final String label;

        if (isDownloading) {
          bgColor = cs.primaryContainer;
          fgColor = cs.onPrimaryContainer;
          borderColor = cs.primary.withValues(alpha: 0.35);
          leading = SizedBox(
            width: 13,
            height: 13,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: state.progress != null && state.progress!.totalItems > 0
                  ? state.progress!.overallFraction
                  : null,
              color: fgColor,
            ),
          );
          label = l10n.offlineBannerActionProgress(state.progressPercent);
        } else if (isSaved) {
          bgColor = cs.primary;
          fgColor = cs.onPrimary;
          borderColor = Colors.transparent;
          leading = Icon(AppIcons.checkmarkCircle, size: 14, color: fgColor);
          label = l10n.offlineBannerActionSaved;
        } else {
          bgColor = cs.surfaceContainerHighest.withValues(alpha: 0.65);
          fgColor = cs.onSurface;
          borderColor = cs.outlineVariant.withValues(alpha: 0.65);
          leading = Icon(AppIcons.offlineDownload, size: 14, color: fgColor);
          label = l10n.offlineBannerActionOffline;
        }

        return Semantics(
          button: true,
          label: l10n.offlineBannerActionTooltip,
          child: Tooltip(
            message: l10n.offlineBannerActionTooltip,
            child: Material(
              key: const Key('course_offline_banner_button'),
              color: bgColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                side: BorderSide(color: borderColor, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 5,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      leading,
                      const SizedBox(width: 4),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: fgColor,
                          fontWeight: FontWeight.w700,
                          fontFeatures: isDownloading
                              ? const [FontFeature.tabularFigures()]
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
