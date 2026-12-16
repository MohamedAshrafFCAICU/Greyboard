import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../../utils/calendar_grid_helper.dart';
import '../app_content_card.dart';

/// GraphSphere-styled agenda event card ported to Greyboard's monochrome
/// design system (`4dp` vertical accent bar, `220ms` `Curves.easeOutCubic`
/// expandable details, conditional edit/delete controls, and busy lock).
class AppCalendarEventCard extends StatelessWidget {
  final String title;
  final String timeLabel;
  final String? accentColorHex;
  final String? dateLabel;
  final String? description;
  final String? footerMeta;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final List<Widget> badges;
  final bool isExpanded;
  final bool isBusy;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const AppCalendarEventCard({
    super.key,
    required this.title,
    required this.timeLabel,
    this.accentColorHex,
    this.dateLabel,
    this.description,
    this.footerMeta,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.badges = const <Widget>[],
    this.isExpanded = false,
    this.isBusy = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  bool get _hasSecondaryAction =>
      secondaryActionLabel != null &&
      secondaryActionLabel!.trim().isNotEmpty &&
      onSecondaryAction != null;

  bool get _hasExpandableContent =>
      (description != null && description!.trim().isNotEmpty) ||
      (footerMeta != null && footerMeta!.trim().isNotEmpty) ||
      _hasSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = CalendarGridHelper.parseHexColor(
      accentColorHex,
      theme.colorScheme.primary,
    );

    return AnimatedOpacity(
      opacity: isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isBusy,
        child: AppContentCard(
          onTap: onTap,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 4.0,
                    height: 40.0,
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: isExpanded ? 3 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              AppIcons.clock,
                              size: 13,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                timeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (dateLabel != null && dateLabel!.trim().isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      dateLabel!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (onEdit != null)
                    IconButton(
                      icon: Icon(
                        AppIcons.edit,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: onEdit,
                    ),
                  if (onDelete != null)
                    IconButton(
                      icon: Icon(
                        AppIcons.trash,
                        size: 18,
                        color: theme.colorScheme.error,
                      ),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: onDelete,
                    ),
                  if (_hasExpandableContent && onTap != null)
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        AppIcons.chevronDown,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              if (badges.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs + 2),
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.md + 4.0,
                  ),
                  child: Wrap(
                    spacing: AppSpacing.xs + 2,
                    runSpacing: AppSpacing.xs,
                    children: badges,
                  ),
                ),
              ],
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional.topCenter,
                child: ClipRect(
                  child: isExpanded && _hasExpandableContent
                      ? Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.md + 4.0,
                            top: AppSpacing.sm,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (description != null &&
                                  description!.trim().isNotEmpty)
                                Text(
                                  description!.trim(),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    height: 1.45,
                                  ),
                                ),
                              if (footerMeta != null &&
                                  footerMeta!.trim().isNotEmpty) ...[
                                if (description != null &&
                                    description!.trim().isNotEmpty)
                                  const SizedBox(height: AppSpacing.xs),
                                Text(
                                  footerMeta!.trim(),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              if (_hasSecondaryAction) ...[
                                if ((description != null &&
                                        description!.trim().isNotEmpty) ||
                                    (footerMeta != null &&
                                        footerMeta!.trim().isNotEmpty))
                                  const SizedBox(height: AppSpacing.xs + 2),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: InkWell(
                                    onTap: onSecondaryAction,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusSm,
                                    ),
                                    child: Padding(
                                      padding:
                                          const EdgeInsetsDirectional.symmetric(
                                            horizontal: AppSpacing.xs,
                                            vertical: 4.0,
                                          ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            secondaryActionLabel!.trim(),
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            AppIcons.chevronForward,
                                            size: 16,
                                            color: theme.colorScheme.primary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
