import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/calendar/app_calendar_event_card.dart';
import '../../domain/entities/calendar_event.dart';
import '../bloc/calendar_state.dart';
import '../utils/calendar_ui_helper.dart';

/// Shared event-card builder used identically by Mobile/Tablet [AppDayEventsSheet]
/// and Desktop's side agenda pane.
Widget buildGlobalCalendarEventCard(
  BuildContext context, {
  required CalendarEvent event,
  required CalendarState state,
  required VoidCallback onToggleExpand,
  VoidCallback? onEditPersonal,
  VoidCallback? onDeletePersonal,
  ValueChanged<String>? onOpenCourse,
}) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final isExpanded = state.expandedEventIds.contains(event.id);
  final isBusy = state.busyEventIds.contains(event.id);

  final badges = <Widget>[
    if (event.isCourse)
      AppStatusBadge(
        label: event.courseName?.trim().isNotEmpty == true
            ? event.courseName!.trim()
            : l10n.navCourses,
        variant: AppStatusBadgeVariant.info,
      )
    else
      AppStatusBadge(
        label: l10n.calendarPersonalBadge,
        variant: AppStatusBadgeVariant.neutral,
      ),
    if (event.isCourse && event.eventType != null)
      AppStatusBadge(
        label: CalendarUiHelper.localizedCourseEventType(
          event.eventType!,
          l10n,
        ),
        variant: CalendarUiHelper.badgeVariantForCourseType(event.eventType!),
      ),
    if (event.isRecurring)
      AppStatusBadge(
        label: l10n.calendarRecurringBadge,
        icon: AppIcons.repeat,
        variant: AppStatusBadgeVariant.neutral,
      ),
  ];

  final canJumpCourse =
      event.isCourse &&
      event.courseId != null &&
      event.courseId!.trim().isNotEmpty &&
      onOpenCourse != null;

  return AppCalendarEventCard(
    key: Key('global_calendar_event_${event.id}'),
    title: event.title,
    timeLabel: CalendarGridHelper.formatTimeRange(
      event.startDateTime,
      event.endDateTime,
      locale: locale,
    ),
    accentColorHex: event.colorHex,
    description: event.description,
    secondaryActionLabel: canJumpCourse ? l10n.calendarOpenCourseAction : null,
    onSecondaryAction: canJumpCourse
        ? () => onOpenCourse(event.courseId!.trim())
        : null,
    badges: badges,
    isExpanded: isExpanded,
    isBusy: isBusy,
    onTap: onToggleExpand,
    onEdit: event.isPersonal ? onEditPersonal : null,
    onDelete: event.isPersonal ? onDeletePersonal : null,
  );
}
