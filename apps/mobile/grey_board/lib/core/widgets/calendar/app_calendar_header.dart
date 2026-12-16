import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_extension.dart';
import '../../theme/theme.dart';
import '../../utils/calendar_grid_helper.dart';
import '../app_action_button.dart';
import '../app_modal_bottom_sheet.dart';

/// GraphSphere-styled month/year header for both Course Calendar and Global
/// Calendar, with tappable `MMM yyyy` month/year modal picker, prev/next month
/// navigation, `Today` pill, and Saturday/Sunday start-of-week toggle.
class AppCalendarHeader extends StatelessWidget {
  final DateTime focusedMonth;
  final bool startOnSaturday;
  final ValueChanged<DateTime> onMonthSelected;
  final VoidCallback onTodayPressed;
  final VoidCallback onToggleWeekStart;
  final Widget? trailingAction;
  final EdgeInsetsGeometry? padding;

  const AppCalendarHeader({
    super.key,
    required this.focusedMonth,
    required this.startOnSaturday,
    required this.onMonthSelected,
    required this.onTodayPressed,
    required this.onToggleWeekStart,
    this.trailingAction,
    this.padding,
  });

  Future<void> _openMonthYearPicker(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await _MonthYearPickerSheet.show(
      context,
      initialMonth: focusedMonth,
    );
    if (picked != null) {
      onMonthSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final monthStr = DateFormat('MMM', locale).format(focusedMonth);
    final yearStr = DateFormat('yyyy', locale).format(focusedMonth);
    final prevMonth = DateTime(focusedMonth.year, focusedMonth.month - 1, 1);
    final nextMonth = DateTime(focusedMonth.year, focusedMonth.month + 1, 1);
    final canGoPrev =
        focusedMonth.year > CalendarGridHelper.minCalendarYear ||
        (focusedMonth.year == CalendarGridHelper.minCalendarYear &&
            focusedMonth.month > 1);
    final canGoNext =
        focusedMonth.year < CalendarGridHelper.maxCalendarYear ||
        (focusedMonth.year == CalendarGridHelper.maxCalendarYear &&
            focusedMonth.month < 12);

    return Padding(
      padding:
          padding ??
          const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs,
          ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: const Key('calendar_month_year_picker_trigger'),
              onTap: () => _openMonthYearPicker(context),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 6.0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        '$monthStr \u2066$yearStr\u2069',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      AppIcons.chevronDown,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          _HeaderIconButton(
            key: const Key('calendar_prev_month_button'),
            icon: AppIcons.chevronBack,
            tooltip: l10n.calendarPrevMonthTooltip,
            onPressed: canGoPrev ? () => onMonthSelected(prevMonth) : null,
          ),
          _TodayPillButton(
            key: const Key('calendar_today_button'),
            label: l10n.calendarTodayAction,
            onPressed: onTodayPressed,
          ),
          _HeaderIconButton(
            key: const Key('calendar_next_month_button'),
            icon: AppIcons.chevronForward,
            tooltip: l10n.calendarNextMonthTooltip,
            onPressed: canGoNext ? () => onMonthSelected(nextMonth) : null,
          ),
          _HeaderIconButton(
            key: const Key('calendar_toggle_week_start_button'),
            icon: AppIcons.calendar,
            tooltip: l10n.calendarToggleWeekStartTooltip,
            isActive: startOnSaturday,
            onPressed: onToggleWeekStart,
          ),
          if (trailingAction != null) ...[
            const SizedBox(width: AppSpacing.xs),
            trailingAction!,
          ],
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isActive;

  const _HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return IconButton(
      icon: Icon(
        icon,
        size: 20,
        color: isActive
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: const EdgeInsets.all(6),
      style: isActive
          ? IconButton.styleFrom(
              backgroundColor: theme.colorScheme.primary.withValues(
                alpha: 0.10,
              ),
            )
          : null,
      onPressed: onPressed,
    );
  }
}

class _TodayPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _TodayPillButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 10.0,
            vertical: 5.0,
          ),
          child: Text(
            label,
            maxLines: 1,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthYearPickerSheet extends StatefulWidget {
  final DateTime initialMonth;

  const _MonthYearPickerSheet({required this.initialMonth});

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialMonth,
  }) {
    return showAppModalBottomSheet<DateTime>(
      context: context,
      builder: (_) => _MonthYearPickerSheet(initialMonth: initialMonth),
    );
  }

  @override
  State<_MonthYearPickerSheet> createState() => _MonthYearPickerSheetState();
}

class _MonthYearPickerSheetState extends State<_MonthYearPickerSheet> {
  static const int _minYear = CalendarGridHelper.minCalendarYear;
  static const int _maxYear = CalendarGridHelper.maxCalendarYear;

  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _year = widget.initialMonth.year.clamp(_minYear, _maxYear);
    _month = widget.initialMonth.month;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();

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
                  l10n.calendarSelectMonthYearTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(AppIcons.clear, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(AppIcons.chevronBack),
                onPressed: _year > _minYear
                    ? () => setState(() => _year--)
                    : null,
              ),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                child: Text(
                  '\u2066$_year\u2069',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(AppIcons.chevronForward),
                onPressed: _year < _maxYear
                    ? () => setState(() => _year++)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpacing.xs + 2,
              crossAxisSpacing: AppSpacing.xs + 2,
              childAspectRatio: 2.35,
            ),
            itemCount: 12,
            itemBuilder: (context, idx) {
              final monthNum = idx + 1;
              final isSelected = monthNum == _month;
              final monthLabel = DateFormat(
                'MMM',
                locale,
              ).format(DateTime(_year, monthNum, 1));

              final selectedBg = Color.alphaBlend(
                theme.colorScheme.primary.withValues(alpha: 0.05),
                theme.colorScheme.surfaceContainerLowest,
              );
              return Material(
                color: isSelected
                    ? selectedBg
                    : theme.colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  side: BorderSide(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => setState(() => _month = monthNum),
                  child: Center(
                    child: Text(
                      monthLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              );
            },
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
                  label: l10n.confirm,
                  onPressed: () =>
                      Navigator.of(context).pop(DateTime(_year, _month, 1)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
