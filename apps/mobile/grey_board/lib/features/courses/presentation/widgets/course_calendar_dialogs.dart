import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';
import '../../domain/entities/course_calendar_event.dart';

/// Monochrome selection card matching Greyboard's Elevated Monochrome Selection
/// Card Standard (`4%–5%` `primary` tint + `1.5dp` `primary` border).
class CalendarScopeOptionCard extends StatelessWidget {
  final Key? cardKey;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  const CalendarScopeOptionCard({
    super.key,
    this.cardKey,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedBg = Color.alphaBlend(
      theme.colorScheme.primary.withValues(alpha: 0.05),
      theme.colorScheme.surfaceContainerLowest,
    );

    return Material(
      key: cardKey,
      color: selected ? selectedBg : theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? theme.colorScheme.primary
                      : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? Icon(
                        AppIcons.check,
                        size: 13,
                        color: theme.colorScheme.onPrimary,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recurring delete confirmation returning `null` if cancelled, `false` for
/// single occurrence, or `true` for entire series. Uses solid `#DC2626` CTA.
Future<bool?> confirmDeleteCourseCalendarEvent(
  BuildContext context, {
  required CourseCalendarEvent event,
}) async {
  final l10n = context.l10n;
  if (!event.isRecurring || event.recurrenceGroupId == null) {
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.calendarDeleteConfirmTitle,
      message: l10n.calendarDeleteConfirmMessage(event.title),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    return confirmed ? false : null;
  }

  return showAppModalBottomSheet<bool>(
    context: context,
    builder: (ctx) => _RecurringDeleteConfirmSheet(eventTitle: event.title),
  );
}

class _RecurringDeleteConfirmSheet extends StatefulWidget {
  final String eventTitle;

  const _RecurringDeleteConfirmSheet({required this.eventTitle});

  @override
  State<_RecurringDeleteConfirmSheet> createState() =>
      _RecurringDeleteConfirmSheetState();
}

class _RecurringDeleteConfirmSheetState
    extends State<_RecurringDeleteConfirmSheet> {
  bool _deleteAll = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return AppBottomSheetSurface(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.calendarDeleteConfirmTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(AppIcons.clear, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.calendarDeleteConfirmMessage(widget.eventTitle),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          CalendarScopeOptionCard(
            cardKey: const Key('calendar_delete_single_option'),
            title: l10n.calendarDeleteSingleTitle,
            subtitle: l10n.calendarDeleteSingleSubtitle,
            selected: !_deleteAll,
            onTap: () => setState(() => _deleteAll = false),
          ),
          const SizedBox(height: AppSpacing.sm),
          CalendarScopeOptionCard(
            cardKey: const Key('calendar_delete_series_option'),
            title: l10n.calendarDeleteSeriesTitle,
            subtitle: l10n.calendarDeleteSeriesSubtitle,
            selected: _deleteAll,
            onTap: () => setState(() => _deleteAll = true),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: AppActionButton(
                  label: l10n.cancel,
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppActionButton(
                  key: const Key('calendar_delete_confirm_button'),
                  label: l10n.delete,
                  variant: AppButtonVariant.danger,
                  icon: AppIcons.trash,
                  onPressed: () => Navigator.of(context).pop(_deleteAll),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
