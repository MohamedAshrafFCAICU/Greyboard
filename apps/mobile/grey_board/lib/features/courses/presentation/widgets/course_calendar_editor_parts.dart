import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_date_picker_field.dart';
import 'course_calendar_dialogs.dart';

/// Combined date + time trigger row used by [CourseCalendarEditorSheet].
class CalendarDateTimeRow extends StatelessWidget {
  final String label;
  final DateTime dateValue;
  final String timeText;
  final bool enabled;
  final VoidCallback onDateTap;
  final VoidCallback onTimeTap;

  const CalendarDateTimeRow({
    super.key,
    required this.label,
    required this.dateValue,
    required this.timeText,
    required this.enabled,
    required this.onDateTap,
    required this.onTimeTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final fill = isOled
        ? AppColors.oledInputFill
        : (theme.isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightInputFill);
    final border = isOled
        ? AppColors.oledBorder
        : (theme.isDark ? theme.colorScheme.outline : AppColors.lightBorder);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          flex: 3,
          child: AppDatePickerField(
            label: label,
            hint: '',
            selectedDate: dateValue,
            enabled: enabled,
            onTap: onDateTap,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 2,
          child: Opacity(
            opacity: enabled ? 1.0 : 0.6,
            child: InkWell(
              onTap: enabled ? onTimeTap : null,
              borderRadius: BorderRadius.circular(14.0),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52.0),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 14.0,
                ),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(14.0),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    Icon(
                      AppIcons.clock,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        timeText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Recurring update scope cards (`This event only` vs `This and future events`).
class RecurringUpdateScopeSection extends StatelessWidget {
  final bool updateAllInGroup;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const RecurringUpdateScopeSection({
    super.key,
    required this.updateAllInGroup,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.calendarRecurringUpdateScopeLabel,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        CalendarScopeOptionCard(
          cardKey: const Key('calendar_edit_single_option'),
          title: l10n.calendarEditSingleTitle,
          subtitle: l10n.calendarEditSingleSubtitle,
          selected: !updateAllInGroup,
          onTap: enabled ? () => onChanged(false) : null,
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        CalendarScopeOptionCard(
          cardKey: const Key('calendar_edit_series_option'),
          title: l10n.calendarEditSeriesTitle,
          subtitle: l10n.calendarEditSeriesSubtitle,
          selected: updateAllInGroup,
          onTap: enabled ? () => onChanged(true) : null,
        ),
        if (updateAllInGroup)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              l10n.calendarEditSeriesTimePreservedNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// Weekly recurrence toggle + `220ms` `Curves.easeOutCubic` end-date reveal.
class WeeklyRecurrenceSection extends StatelessWidget {
  final bool isRecurring;
  final DateTime? recurrenceEndDate;
  final bool enabled;
  final ValueChanged<bool> onToggled;
  final VoidCallback onPickEndDate;

  const WeeklyRecurrenceSection({
    super.key,
    required this.isRecurring,
    required this.recurrenceEndDate,
    required this.enabled,
    required this.onToggled,
    required this.onPickEndDate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile.adaptive(
          key: const Key('calendar_recurring_switch'),
          contentPadding: EdgeInsets.zero,
          value: isRecurring,
          onChanged: enabled ? onToggled : null,
          title: Text(
            l10n.calendarRecurringToggleLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            l10n.calendarRecurringToggleSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topCenter,
          child: ClipRect(
            child: isRecurring
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: AppDatePickerField(
                      fieldKey: const Key('calendar_recurrence_end_field'),
                      label: l10n.calendarRecurrenceEndLabel,
                      hint: l10n.calendarSelectDateHint,
                      selectedDate: recurrenceEndDate,
                      enabled: enabled,
                      onTap: onPickEndDate,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
