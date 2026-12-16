import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_extension.dart';
import '../../theme/theme.dart';
import '../../utils/calendar_grid_helper.dart';
import '../app_action_button.dart';
import '../app_modal_bottom_sheet.dart';
import '../empty_state_indicator.dart';

typedef DayEventsLiveBuilder =
    ({int itemCount, List<Widget> itemCards}) Function(
      BuildContext sheetContext,
    );

/// GraphSphere-styled day agenda bottom sheet wrapped in Greyboard's
/// [AppBottomSheetSurface] (`showAppModalBottomSheet`, zero `Dismissible`
/// state-fighting).
class AppDayEventsSheet extends StatelessWidget {
  final DateTime selectedDate;
  final int itemCount;
  final List<Widget> itemCards;
  final DayEventsLiveBuilder? liveBuilder;
  final VoidCallback? onAddEvent;

  const AppDayEventsSheet({
    super.key,
    required this.selectedDate,
    this.itemCount = 0,
    this.itemCards = const <Widget>[],
    this.liveBuilder,
    this.onAddEvent,
  });

  static Future<void> show(
    BuildContext context, {
    required DateTime selectedDate,
    required int itemCount,
    required List<Widget> itemCards,
    VoidCallback? onAddEvent,
  }) {
    return showAppModalBottomSheet<void>(
      context: context,
      builder: (_) => AppDayEventsSheet(
        selectedDate: selectedDate,
        itemCount: itemCount,
        itemCards: itemCards,
        onAddEvent: onAddEvent,
      ),
    );
  }

  static Future<void> showLive(
    BuildContext context, {
    required DateTime selectedDate,
    required DayEventsLiveBuilder liveBuilder,
    Widget Function(BuildContext context, Widget child)? sheetWrapper,
    VoidCallback? onAddEvent,
  }) {
    return showAppModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final sheet = AppDayEventsSheet(
          selectedDate: selectedDate,
          liveBuilder: liveBuilder,
          onAddEvent: onAddEvent,
        );
        return sheetWrapper != null ? sheetWrapper(ctx, sheet) : sheet;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateHeader = CalendarGridHelper.formatDateHeader(
      selectedDate,
      todayLabel: l10n.calendarTodayAction,
      tomorrowLabel: l10n.calendarTomorrowLabel,
      yesterdayLabel: l10n.calendarYesterdayLabel,
      locale: locale,
    );
    final resolved = liveBuilder?.call(context);
    final effectiveCount = resolved?.itemCount ?? itemCount;
    final effectiveCards = resolved?.itemCards ?? itemCards;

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateHeader,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.calendarEventsCount(effectiveCount),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(AppIcons.clear, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const Divider(height: AppSpacing.md),
          Flexible(
            child: effectiveCards.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: EmptyStateIndicator(
                      icon: AppIcons.eventNote,
                      title: l10n.calendarNoEventsDayTitle,
                      message: l10n.calendarNoEventsDaySubtitle,
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: effectiveCards.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, idx) => effectiveCards[idx],
                  ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppActionButton(
                  label: l10n.close,
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              if (onAddEvent != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppActionButton(
                    label: l10n.calendarAddEventAction,
                    icon: AppIcons.add,
                    onPressed: () {
                      Navigator.of(context).pop();
                      onAddEvent?.call();
                    },
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
