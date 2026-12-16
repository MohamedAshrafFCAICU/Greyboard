import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/notifications_refresh_bus.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/calendar_grid_helper.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/calendar/app_calendar_grid.dart';
import '../../../../core/widgets/calendar/app_calendar_skeleton.dart';
import '../../../../core/widgets/calendar/app_day_events_sheet.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/entities/calendar_inputs.dart';
import '../bloc/calendar_bloc.dart';
import '../bloc/calendar_event.dart';
import '../bloc/calendar_state.dart';
import '../utils/calendar_ui_helper.dart';
import '../widgets/calendar_dialogs.dart';
import '../widgets/calendar_event_card_builder.dart';
import '../widgets/components/calendar_desktop_layout.dart';
import '../widgets/components/calendar_mobile_layout.dart';
import '../widgets/components/calendar_tablet_layout.dart';
import '../widgets/personal_event_editor_sheet.dart';

/// Global Aggregated & Personal Calendar tab inside [MainAppShell] (`/calendar`).
class CalendarScreen extends StatefulWidget {
  final CalendarBloc? bloc;

  const CalendarScreen({super.key, this.bloc});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late final CalendarBloc _bloc;
  late final bool _ownsBloc;

  @override
  void initState() {
    super.initState();
    if (widget.bloc != null) {
      _bloc = widget.bloc!;
      _ownsBloc = false;
    } else {
      CalendarBloc? existing;
      try {
        existing = context.read<CalendarBloc>();
      } catch (_) {
        existing = null;
      }
      if (existing != null) {
        _bloc = existing;
        _ownsBloc = false;
      } else {
        _bloc = sl<CalendarBloc>();
        _ownsBloc = true;
      }
    }
    _bloc.add(const CalendarLoadRequested());
  }

  @override
  void dispose() {
    if (_ownsBloc) {
      _bloc.close();
    }
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (sl.isRegistered<NotificationsRefreshBus>()) {
      sl<NotificationsRefreshBus>().requestRefresh();
    }
    _bloc.add(const CalendarLoadRequested(forceRefresh: true));
    await _bloc.stream.firstWhere(
      (s) => !s.isRefreshing && s.status != CalendarStatus.loading,
    );
  }

  Future<void> _openCreateSheet({DateTime? initialDate}) async {
    await PersonalEventEditorSheet.showAndCreate(
      context,
      bloc: _bloc,
      initialDate: initialDate ?? _bloc.state.selectedDate,
    );
  }

  Future<void> _handleDelete(CalendarEvent event) async {
    final deleteAll = await confirmDeletePersonalEvent(context, event: event);
    if (deleteAll == null || !mounted) return;
    _bloc.add(
      CalendarDeleteRequested(
        DeletePersonalEventInput(
          eventId: event.id,
          deleteAll: deleteAll,
          recurrenceGroupId: event.recurrenceGroupId,
        ),
      ),
    );
  }

  Future<void> _openCourseCalendar(String courseId) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await context.push(AppRouter.courseCalendarLocation(courseId));
    if (mounted) {
      _bloc.add(const CalendarLoadRequested(forceRefresh: true));
    }
  }

  Widget _buildEventCard(
    BuildContext cardContext, {
    required CalendarEvent event,
    required CalendarState state,
    BuildContext? sheetContextToClose,
  }) {
    void closeSheetIfOpen() {
      if (sheetContextToClose != null) {
        Navigator.of(sheetContextToClose).pop();
      }
    }

    return buildGlobalCalendarEventCard(
      cardContext,
      event: event,
      state: state,
      onToggleExpand: () => _bloc.add(CalendarEventExpansionToggled(event.id)),
      onEditPersonal: event.isPersonal
          ? () {
              closeSheetIfOpen();
              PersonalEventEditorSheet.showAndEdit(
                context,
                bloc: _bloc,
                event: event,
              );
            }
          : null,
      onDeletePersonal: event.isPersonal
          ? () {
              closeSheetIfOpen();
              _handleDelete(event);
            }
          : null,
      onOpenCourse: (courseId) {
        closeSheetIfOpen();
        _openCourseCalendar(courseId);
      },
    );
  }

  void _openDayEventsSheet(DateTime day) {
    final normalizedDay = CalendarGridHelper.localDateKey(day);
    _bloc.add(CalendarDateSelected(normalizedDay));

    AppDayEventsSheet.showLive(
      context,
      selectedDate: normalizedDay,
      onAddEvent: () => _openCreateSheet(initialDate: normalizedDay),
      sheetWrapper: (ctx, child) => BlocProvider<CalendarBloc>.value(
        value: _bloc,
        child: BlocBuilder<CalendarBloc, CalendarState>(
          builder: (_, _) => child,
        ),
      ),
      liveBuilder: (sheetCtx) {
        final liveState = sheetCtx.watch<CalendarBloc>().state;
        final grouped =
            CalendarGridHelper.groupEventsByLocalDate<CalendarEvent>(
              liveState.filteredEvents,
              startOf: (e) => e.startDateTime,
              endOf: (e) => e.endDateTime,
            );
        final dayEvents = grouped[normalizedDay] ?? const <CalendarEvent>[];
        return (
          itemCount: dayEvents.length,
          itemCards: dayEvents
              .map(
                (event) => _buildEventCard(
                  sheetCtx,
                  event: event,
                  state: liveState,
                  sheetContextToClose: sheetCtx,
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return FeatureSubScreenShell(
      isStandalone: false,
      enableScroll: false,
      body: BlocProvider<CalendarBloc>.value(
        value: _bloc,
        child: BlocConsumer<CalendarBloc, CalendarState>(
          listenWhen: (prev, curr) =>
              prev.actionTimestamp != curr.actionTimestamp,
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            if (state.lastMutation == CalendarMutationKind.deleted) {
              SnackBarUtils.showSuccess(
                context,
                l10n.calendarEventDeletedToast,
              );
              _bloc.add(const CalendarFeedbackCleared());
              return;
            }
            if (state.actionError != null && !state.isSubmitting) {
              SnackBarUtils.showError(
                context,
                CalendarUiHelper.resolveActionError(state, l10n),
              );
              _bloc.add(const CalendarFeedbackCleared());
            }
          },
          builder: (context, state) {
            if (!state.hasVisibleContent &&
                (state.status == CalendarStatus.initial ||
                    state.status == CalendarStatus.loading)) {
              return AdaptiveLayoutManager(
                mobileLayout: (_) => const AppCalendarSkeleton.mobile(),
                tabletLayout: (_) => const AppCalendarSkeleton.tablet(),
                desktopLayout: (_) => const AppCalendarSkeleton.desktop(),
              );
            }

            if (!state.hasVisibleContent &&
                state.status == CalendarStatus.error) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: AppLayout.bottomShellClearance(context),
                ),
                child: EmptyStateIndicator(
                  icon: AppIcons.statusError,
                  title: l10n.calendarLoadErrorTitle,
                  message: CalendarUiHelper.resolveActionError(state, l10n),
                  actionText: l10n.retry,
                  onAction: () => _bloc.add(
                    const CalendarLoadRequested(forceRefresh: true),
                  ),
                ),
              );
            }

            final grouped =
                CalendarGridHelper.groupEventsByLocalDate<CalendarEvent>(
                  state.filteredEvents,
                  startOf: (e) => e.startDateTime,
                  endOf: (e) => e.endDateTime,
                );
            final markersByDay = grouped.map(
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
            final selectedKey = CalendarGridHelper.localDateKey(
              state.selectedDate,
            );
            final dayEvents = grouped[selectedKey] ?? const <CalendarEvent>[];
            final courseOptions = state.courseOptions;

            return AdaptiveLayoutManager(
              mobileLayout: (_) => CalendarMobileLayout(
                focusedMonth: state.focusedMonth,
                selectedDate: state.selectedDate,
                startOnSaturday: state.startOnSaturday,
                sourceFilter: state.sourceFilter,
                selectedCourseId: state.selectedCourseId,
                courseOptions: courseOptions,
                markersByDay: markersByDay,
                onRefresh: _handleRefresh,
                onMonthChanged: (m) => _bloc.add(CalendarMonthChanged(m)),
                onDaySelected: _openDayEventsSheet,
                onTodayPressed: () => _bloc.add(const CalendarTodayRequested()),
                onToggleWeekStart: () =>
                    _bloc.add(const CalendarWeekStartToggled()),
                onSourceFilterChanged: (f) =>
                    _bloc.add(CalendarSourceFilterChanged(f)),
                onCourseFilterSelected: (id) =>
                    _bloc.add(CalendarCourseFilterSelected(id)),
                onAddPersonalEvent: () => _openCreateSheet(),
              ),
              tabletLayout: (_) => CalendarTabletLayout(
                focusedMonth: state.focusedMonth,
                selectedDate: state.selectedDate,
                startOnSaturday: state.startOnSaturday,
                sourceFilter: state.sourceFilter,
                selectedCourseId: state.selectedCourseId,
                courseOptions: courseOptions,
                markersByDay: markersByDay,
                onRefresh: _handleRefresh,
                onMonthChanged: (m) => _bloc.add(CalendarMonthChanged(m)),
                onDaySelected: _openDayEventsSheet,
                onTodayPressed: () => _bloc.add(const CalendarTodayRequested()),
                onToggleWeekStart: () =>
                    _bloc.add(const CalendarWeekStartToggled()),
                onSourceFilterChanged: (f) =>
                    _bloc.add(CalendarSourceFilterChanged(f)),
                onCourseFilterSelected: (id) =>
                    _bloc.add(CalendarCourseFilterSelected(id)),
                onAddPersonalEvent: () => _openCreateSheet(),
              ),
              desktopLayout: (_) => CalendarDesktopLayout(
                focusedMonth: state.focusedMonth,
                selectedDate: state.selectedDate,
                startOnSaturday: state.startOnSaturday,
                sourceFilter: state.sourceFilter,
                selectedCourseId: state.selectedCourseId,
                courseOptions: courseOptions,
                markersByDay: markersByDay,
                dayEvents: dayEvents,
                onRefresh: _handleRefresh,
                onMonthChanged: (m) => _bloc.add(CalendarMonthChanged(m)),
                onDaySelected: (day) => _bloc.add(CalendarDateSelected(day)),
                onTodayPressed: () => _bloc.add(const CalendarTodayRequested()),
                onToggleWeekStart: () =>
                    _bloc.add(const CalendarWeekStartToggled()),
                onSourceFilterChanged: (f) =>
                    _bloc.add(CalendarSourceFilterChanged(f)),
                onCourseFilterSelected: (id) =>
                    _bloc.add(CalendarCourseFilterSelected(id)),
                onAddPersonalEvent: () => _openCreateSheet(),
                eventCardBuilder: (event) =>
                    _buildEventCard(context, event: event, state: state),
              ),
            );
          },
        ),
      ),
    );
  }
}
