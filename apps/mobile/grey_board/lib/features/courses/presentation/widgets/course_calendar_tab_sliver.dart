import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/calendar/app_calendar_event_card.dart';
import '../../../../core/widgets/calendar/app_calendar_grid.dart';
import '../../../../core/widgets/calendar/app_calendar_header.dart';
import '../../../../core/widgets/calendar/app_calendar_skeleton.dart';
import '../../../../core/widgets/calendar/app_day_events_sheet.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_calendar_event.dart';
import '../../domain/entities/course_calendar_inputs.dart';
import '../../domain/entities/course_detail.dart';
import '../bloc/course_calendar_bloc.dart';
import '../bloc/course_calendar_event.dart';
import '../bloc/course_calendar_state.dart';
import '../utils/course_calendar_ui_helper.dart';
import 'course_calendar_dialogs.dart';
import 'course_calendar_editor_sheet.dart';

/// Sliver-based Course Calendar tab embedded inside [CourseWorkspaceScreen]'s
/// `CustomScrollView` (Rule 15: zero redundant section title row).
class CourseCalendarTabSliver extends StatelessWidget {
  final CourseDetail course;
  final CourseCalendarBloc bloc;
  final String? currentUserId;
  final String? currentUserFullName;
  final VoidCallback? onAccessRevoked;

  const CourseCalendarTabSliver({
    super.key,
    required this.course,
    required this.bloc,
    this.currentUserId,
    this.currentUserFullName,
    this.onAccessRevoked,
  });

  Future<void> _handleDelete(
    BuildContext context,
    CourseCalendarEvent event,
  ) async {
    final deleteAll = await confirmDeleteCourseCalendarEvent(
      context,
      event: event,
    );
    if (deleteAll == null || !context.mounted) return;
    bloc.add(
      CourseCalendarDeleteRequested(
        DeleteCourseCalendarEventInput(
          courseId: course.courseId,
          eventId: event.id,
          deleteAll: deleteAll,
          recurrenceGroupId: event.recurrenceGroupId,
        ),
      ),
    );
  }

  Widget _buildEventCard(
    BuildContext context,
    CourseCalendarEvent event,
    CourseCalendarState state,
  ) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final canEdit = CourseCalendarUiHelper.canModifyEvent(course, event);
    final isExpanded = state.expandedEventIds.contains(event.id);
    final isBusy = state.busyEventIds.contains(event.id);

    final badges = <Widget>[
      AppStatusBadge(
        label: CourseCalendarUiHelper.localizedEventType(event.eventType, l10n),
        variant: CourseCalendarUiHelper.badgeVariantForType(event.eventType),
      ),
      if (event.isAutoSynced)
        AppStatusBadge(
          label: l10n.calendarAutoSyncedBadge,
          variant: AppStatusBadgeVariant.neutral,
        ),
      if (event.isRecurring)
        AppStatusBadge(
          label: l10n.calendarRecurringBadge,
          icon: AppIcons.repeat,
          variant: AppStatusBadgeVariant.neutral,
        ),
    ];

    return AppCalendarEventCard(
      key: Key('course_calendar_event_${event.id}'),
      title: event.title,
      timeLabel: CalendarGridHelper.formatTimeRange(
        event.startDateTime,
        event.endDateTime,
        locale: locale,
      ),
      accentColorHex: event.colorHex,
      description: event.description,
      footerMeta: CourseCalendarUiHelper.resolveCreatedByMeta(
        event.createdByUserName,
        l10n: l10n,
        currentUserId: currentUserId,
        currentUserFullName: currentUserFullName,
      ),
      badges: badges,
      isExpanded: isExpanded,
      isBusy: isBusy,
      onTap: () => bloc.add(CourseCalendarEventExpansionToggled(event.id)),
      onEdit: canEdit
          ? () => CourseCalendarEditorSheet.showAndEdit(
              context,
              courseId: course.courseId,
              bloc: bloc,
              event: event,
            )
          : null,
      onDelete: canEdit ? () => _handleDelete(context, event) : null,
    );
  }

  void _openDayOverflowSheet(
    BuildContext context,
    DateTime day,
    List<CourseCalendarEvent> dayEvents,
    CourseCalendarState state,
  ) {
    final canManage = CourseCalendarUiHelper.canManageCalendar(course);
    AppDayEventsSheet.show(
      context,
      selectedDate: day,
      itemCount: dayEvents.length,
      itemCards: dayEvents
          .map((e) => _buildEventCard(context, e, state))
          .toList(growable: false),
      onAddEvent: canManage
          ? () => CourseCalendarEditorSheet.showAndCreate(
              context,
              courseId: course.courseId,
              bloc: bloc,
              initialDate: day,
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canManage = CourseCalendarUiHelper.canManageCalendar(course);

    return BlocConsumer<CourseCalendarBloc, CourseCalendarState>(
      bloc: bloc,
      listenWhen: (prev, curr) =>
          prev.accessRevoked != curr.accessRevoked ||
          prev.actionTimestamp != curr.actionTimestamp,
      listener: (context, state) {
        if (state.accessRevoked) {
          onAccessRevoked?.call();
          return;
        }
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.lastMutation == CourseCalendarMutationKind.deleted) {
          SnackBarUtils.showSuccess(context, l10n.calendarEventDeletedToast);
          bloc.add(const CourseCalendarFeedbackCleared());
          return;
        }
        if (state.actionError != null && !state.isSubmitting) {
          SnackBarUtils.showError(
            context,
            CourseCalendarUiHelper.resolveActionError(state, l10n),
          );
          bloc.add(const CourseCalendarFeedbackCleared());
        }
      },
      builder: (context, state) {
        if (!state.hasVisibleContent &&
            (state.status == CourseCalendarStatus.initial ||
                state.status == CourseCalendarStatus.loading)) {
          return const SliverToBoxAdapter(child: AppCalendarSkeleton.sliver());
        }

        if (!state.hasVisibleContent &&
            state.status == CourseCalendarStatus.error) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: canManage ? 88 : 0),
              child: EmptyStateIndicator(
                icon: AppIcons.statusError,
                title: l10n.calendarLoadErrorTitle,
                message: CourseCalendarUiHelper.resolveActionError(state, l10n),
                actionText: l10n.retry,
                onAction: () => bloc.add(
                  const CourseCalendarLoadRequested(forceRefresh: true),
                ),
              ),
            ),
          );
        }

        final groupedEvents =
            CalendarGridHelper.groupEventsByLocalDate<CourseCalendarEvent>(
              state.events,
              startOf: (e) => e.startDateTime,
              endOf: (e) => e.endDateTime,
            );
        final markersByDay = groupedEvents.map(
          (day, list) => MapEntry<DateTime, List<CalendarGridMarker>>(
            day,
            list
                .map(
                  (e) => CalendarGridMarker(
                    id: e.id,
                    title: e.title,
                    colorHex: e.colorHex,
                  ),
                )
                .toList(growable: false),
          ),
        );
        final selectedDayKey = CalendarGridHelper.localDateKey(
          state.selectedDate,
        );
        final dayEvents =
            groupedEvents[selectedDayKey] ?? const <CourseCalendarEvent>[];

        final calendarCard = AppContentCard(
          padding: const EdgeInsets.all(AppSpacing.sm + 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCalendarHeader(
                focusedMonth: state.focusedMonth,
                startOnSaturday: state.startOnSaturday,
                onMonthSelected: (m) => bloc.add(CourseCalendarMonthChanged(m)),
                onTodayPressed: () =>
                    bloc.add(const CourseCalendarTodayRequested()),
                onToggleWeekStart: () =>
                    bloc.add(const CourseCalendarWeekStartToggled()),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppCalendarGrid(
                focusedMonth: state.focusedMonth,
                selectedDate: state.selectedDate,
                markersByDay: markersByDay,
                startOnSaturday: state.startOnSaturday,
                onMonthChanged: (m) => bloc.add(CourseCalendarMonthChanged(m)),
                onDaySelected: (day) =>
                    bloc.add(CourseCalendarDateSelected(day)),
              ),
            ],
          ),
        );

        final agendaPane = _SelectedDayAgendaSection(
          selectedDate: state.selectedDate,
          dayEvents: dayEvents,
          hasAnyCourseEvents: state.events.isNotEmpty,
          canManage: canManage,
          onOpenSheet: dayEvents.length > 2
              ? () => _openDayOverflowSheet(
                  context,
                  state.selectedDate,
                  dayEvents,
                  state,
                )
              : null,
          onAddEvent: canManage
              ? () => CourseCalendarEditorSheet.showAndCreate(
                  context,
                  courseId: course.courseId,
                  bloc: bloc,
                  initialDate: state.selectedDate,
                )
              : null,
          itemBuilder: (e) => _buildEventCard(context, e, state),
        );

        return SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 900) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: calendarCard),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(flex: 5, child: agendaPane),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      calendarCard,
                      const SizedBox(height: AppSpacing.md),
                      agendaPane,
                    ],
                  );
                },
              ),
            ),
            if (canManage)
              const SliverToBoxAdapter(child: SizedBox(height: 88)),
          ],
        );
      },
    );
  }
}

class _SelectedDayAgendaSection extends StatelessWidget {
  final DateTime selectedDate;
  final List<CourseCalendarEvent> dayEvents;
  final bool hasAnyCourseEvents;
  final bool canManage;
  final VoidCallback? onOpenSheet;
  final VoidCallback? onAddEvent;
  final Widget Function(CourseCalendarEvent event) itemBuilder;

  const _SelectedDayAgendaSection({
    required this.selectedDate,
    required this.dayEvents,
    required this.hasAnyCourseEvents,
    required this.canManage,
    required this.onOpenSheet,
    required this.onAddEvent,
    required this.itemBuilder,
  });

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                dateHeader,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (dayEvents.isNotEmpty)
              Text(
                l10n.calendarEventsCount(dayEvents.length),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (onOpenSheet != null)
              IconButton(
                icon: const Icon(AppIcons.fullscreenEnter, size: 18),
                visualDensity: VisualDensity.compact,
                onPressed: onOpenSheet,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        if (dayEvents.isEmpty)
          Padding(
            padding: EdgeInsetsDirectional.only(
              top: AppSpacing.xs,
              bottom: canManage ? AppSpacing.sm : 0,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 324),
                child: EmptyStateIndicator(
                  icon: AppIcons.eventNote,
                  title: hasAnyCourseEvents
                      ? l10n.calendarNoEventsDayTitle
                      : l10n.calendarEmptyCourseTitle,
                  message: hasAnyCourseEvents
                      ? l10n.calendarNoEventsDaySubtitle
                      : (canManage
                            ? l10n.calendarEmptyInstructorSubtitle
                            : l10n.calendarEmptyStudentSubtitle),
                  actionText: canManage ? l10n.calendarAddEventAction : null,
                  onAction: onAddEvent,
                ),
              ),
            ),
          )
        else
          ...List.generate(
            dayEvents.length,
            (i) => Padding(
              padding: EdgeInsets.only(
                bottom: i == dayEvents.length - 1 ? 0 : AppSpacing.sm,
              ),
              child: itemBuilder(dayEvents[i]),
            ),
          ),
      ],
    );
  }
}
