import 'package:material_ui/material_ui.dart';

import '../l10n/l10n_extension.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';

/// Shared caller-controlled collapsible container for pinned sections.
///
/// Collapsed state renders a compact single-row header (~56dp) with a tinted
/// leading icon, title, LTR-isolated count pill, status summary line, and
/// [AppIcons.chevronDown]/[AppIcons.chevronUp] chevron. Expanded state smoothly
/// animates the optional [caption] and [child] via [AnimatedSize] + [ClipRect].
class AppCollapsibleSection extends StatelessWidget {
  final String title;
  final int count;
  final String? summaryText;
  final String? caption;
  final IconData icon;
  final Color? accentBackground;
  final Color? accentForeground;
  final bool isExpanded;
  final VoidCallback onToggle;
  final Widget child;
  final String? semanticsLabel;

  const AppCollapsibleSection({
    super.key,
    required this.title,
    required this.count,
    this.summaryText,
    this.caption,
    required this.icon,
    this.accentBackground,
    this.accentForeground,
    required this.isExpanded,
    required this.onToggle,
    required this.child,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isOled = theme.scaffoldBackgroundColor == AppColors.oledBackground;

    final cardBg = isOled
        ? AppColors.oledCard
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightSurface);
    final cardBorder = isOled
        ? AppColors.oledBorder
        : (isDark ? theme.colorScheme.outline : AppColors.lightBorder);
    final textSecondary = isOled
        ? AppColors.oledTextSecondary
        : (isDark
              ? theme.colorScheme.onSurfaceVariant
              : AppColors.lightTextSecondary);
    final pillFill = isOled
        ? AppColors.oledSurface
        : (isDark
              ? theme.colorScheme.surfaceContainerHighest
              : AppColors.lightInputFill);
    final accentBg = accentBackground ?? theme.colorScheme.secondaryContainer;
    final accentFg = accentForeground ?? theme.colorScheme.onSecondaryContainer;

    final trimmedSummary = summaryText?.trim() ?? '';
    final trimmedCaption = caption?.trim() ?? '';
    final isolatedCount = '\u2066$count\u2069';
    final stateSemantic = isExpanded
        ? context.l10n.collapsibleSectionExpandedSemantic
        : context.l10n.collapsibleSectionCollapsedSemantic;
    final resolvedSemantics =
        semanticsLabel ?? '$title ($count) — $stateSemantic';

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: cardBorder, width: 1.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: isExpanded,
            label: resolvedSemantics,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52.0),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.sm + AppSpacing.xs,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36.0,
                          height: 36.0,
                          decoration: BoxDecoration(
                            color: accentBg,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusSm,
                            ),
                          ),
                          child: Icon(icon, size: 18.0, color: accentFg),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7.0,
                                      vertical: 2.0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pillFill,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusPill,
                                      ),
                                      border: Border.all(
                                        color: cardBorder,
                                        width: 0.7,
                                      ),
                                    ),
                                    child: Text(
                                      isolatedCount,
                                      maxLines: 1,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: accentFg,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              if (trimmedSummary.isNotEmpty) ...[
                                const SizedBox(height: 2.0),
                                Text(
                                  trimmedSummary,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11.5,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          isExpanded
                              ? AppIcons.chevronUp
                              : AppIcons.chevronDown,
                          size: 22.0,
                          color: textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOutCubic,
            alignment: AlignmentDirectional.topCenter,
            child: ClipRect(
              child: isExpanded
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.sm + AppSpacing.xs,
                        end: AppSpacing.sm + AppSpacing.xs,
                        bottom: AppSpacing.sm + AppSpacing.xs,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Divider(color: cardBorder, height: 1.0),
                          if (trimmedCaption.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              trimmedCaption,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11.5,
                                color: textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          child,
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
