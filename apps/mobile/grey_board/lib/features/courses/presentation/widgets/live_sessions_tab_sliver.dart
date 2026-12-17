import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_live_session.dart';
import '../bloc/course_live_sessions_bloc.dart';
import '../bloc/course_live_sessions_event.dart';
import '../bloc/course_live_sessions_state.dart';
import '../utils/live_session_room_route_args.dart';
import '../utils/live_session_ui_helper.dart';
import 'create_live_session_sheet.dart';
import 'live_session_card.dart';
import 'live_session_violations_sheet.dart';

/// Sliver-based Course Live Sessions tab inside [CourseWorkspaceScreen].
class LiveSessionsTabSliver extends StatelessWidget {
  final CourseDetail course;
  final CourseLiveSessionsBloc bloc;
  final void Function(CourseDetail course, CourseLiveSession session)?
  onOpenRoomOverride;
  final VoidCallback? onAccessRevoked;

  const LiveSessionsTabSliver({
    super.key,
    required this.course,
    required this.bloc,
    this.onOpenRoomOverride,
    this.onAccessRevoked,
  });

  void _openRoom(BuildContext context, CourseLiveSession session) {
    final override = onOpenRoomOverride;
    if (override != null) {
      override(course, session);
      return;
    }
    unawaited(
      context.push(
        AppRouter.liveSessionRoomLocation(course.courseId, session.id),
        extra: LiveSessionRoomRouteArgs(course: course, session: session),
      ),
    );
  }

  Future<void> _confirmEndSession(
    BuildContext context,
    CourseLiveSession session,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.liveSessionEndConfirmTitle,
      message: l10n.liveSessionEndConfirmMessage(session.title),
      confirmLabel: l10n.liveSessionEndAction,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.stopCircle,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(CourseLiveSessionEndRequested(session.id));
  }

  Future<void> _confirmDeleteSession(
    BuildContext context,
    CourseLiveSession session,
  ) async {
    final l10n = context.l10n;
    final confirmed = await AppDialog.confirm(
      context,
      title: l10n.liveSessionDeleteConfirmTitle,
      message: l10n.liveSessionDeleteConfirmMessage(session.title),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
      icon: AppIcons.trash,
    );
    if (!confirmed || !context.mounted) return;
    bloc.add(CourseLiveSessionDeleteRequested(session.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canManage = LiveSessionUiHelper.canManageSessions(course);
    final bottomClearance = canManage ? 80.0 : 0.0;

    return BlocConsumer<CourseLiveSessionsBloc, CourseLiveSessionsState>(
      bloc: bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp ||
          prev.accessRevoked != curr.accessRevoked,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.accessRevoked) {
          onAccessRevoked?.call();
          return;
        }
        if (state.actionMessage == CourseLiveSessionsBloc.startedMessageKey) {
          SnackBarUtils.showSuccess(context, l10n.liveSessionStartedToast);
          bloc.add(const CourseLiveSessionsFeedbackCleared());
          return;
        }
        if (state.actionMessage == CourseLiveSessionsBloc.endedMessageKey) {
          SnackBarUtils.showSuccess(context, l10n.liveSessionEndedToast);
          bloc.add(const CourseLiveSessionsFeedbackCleared());
          return;
        }
        if (state.actionMessage == CourseLiveSessionsBloc.deletedMessageKey) {
          SnackBarUtils.showSuccess(context, l10n.liveSessionDeletedToast);
          bloc.add(const CourseLiveSessionsFeedbackCleared());
          return;
        }
        if ((state.actionError != null && state.actionError!.isNotEmpty) ||
            (state.actionErrorCode != null &&
                state.actionErrorCode!.isNotEmpty)) {
          SnackBarUtils.showError(
            context,
            LiveSessionUiHelper.resolveError(
              state.actionErrorCode,
              state.actionError,
              l10n,
            ),
          );
          bloc.add(const CourseLiveSessionsFeedbackCleared());
        }
      },
      builder: (context, state) {
        if (!state.hasVisibleContent &&
            (state.status == CourseLiveSessionsStatus.initial ||
                state.status == CourseLiveSessionsStatus.loading)) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: const _LiveSessionsSkeletonList(),
            ),
          );
        }

        if (!state.hasVisibleContent &&
            state.status == CourseLiveSessionsStatus.error) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: EmptyStateIndicator(
                icon: AppIcons.statusError,
                title: l10n.liveSessionsLoadErrorTitle,
                message: state.errorMessage ?? l10n.unexpectedError,
                actionText: l10n.retry,
                onAction: () => bloc.add(
                  const CourseLiveSessionsLoadRequested(forceRefresh: true),
                ),
              ),
            ),
          );
        }

        if (state.sessions.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomClearance),
              child: EmptyStateIndicator(
                icon: AppIcons.videocamOff,
                title: l10n.liveSessionsEmptyTitle,
                message: course.isArchived
                    ? l10n.liveSessionsArchivedEmptyMessage
                    : (canManage
                          ? l10n.liveSessionsEmptyInstructorMessage
                          : l10n.liveSessionsEmptyStudentMessage),
                actionText: canManage ? l10n.liveSessionCreateTitle : null,
                onAction: canManage
                    ? () => CreateLiveSessionSheet.showAndCreate(
                        context,
                        courseId: course.courseId,
                        bloc: bloc,
                        onAccessRevoked: onAccessRevoked,
                      )
                    : null,
              ),
            ),
          );
        }

        return SliverMainAxisGroup(
          slivers: [
            if (course.isArchived)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: AppContentCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(
                          AppIcons.archivedFill,
                          size: 18,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.liveSessionsArchivedReadOnlyNotice,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            SliverList.separated(
              itemCount: state.sessions.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (ctx, index) {
                final session = state.sessions[index];
                final isLast = index == state.sessions.length - 1;
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: isLast ? bottomClearance : 0.0,
                  ),
                  child: LiveSessionCard(
                    course: course,
                    session: session,
                    isBusy: state.busySessionIds.contains(session.id),
                    onJoin: () => _openRoom(ctx, session),
                    onStart: () =>
                        bloc.add(CourseLiveSessionStartRequested(session.id)),
                    onEnd: () => _confirmEndSession(ctx, session),
                    onDelete: () => _confirmDeleteSession(ctx, session),
                    onViewViolations: () => LiveSessionViolationsSheet.show(
                      ctx,
                      session: session,
                      bloc: bloc,
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _LiveSessionsSkeletonList extends StatelessWidget {
  const _LiveSessionsSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (index) => Padding(
          padding: EdgeInsets.only(bottom: index == 2 ? 0 : AppSpacing.md),
          child: const AppContentCard(
            padding: EdgeInsets.all(AppSpacing.md),
            child: SkeletonLoader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SkeletonBone(width: 72, height: 22),
                      SizedBox(width: AppSpacing.xs),
                      SkeletonBone(width: 110, height: 22),
                    ],
                  ),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBone(width: 220, height: 18),
                  SizedBox(height: AppSpacing.xs + 2),
                  SkeletonBone(width: 160, height: 13),
                  SizedBox(height: AppSpacing.md),
                  SkeletonBone(width: 130, height: 38),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
