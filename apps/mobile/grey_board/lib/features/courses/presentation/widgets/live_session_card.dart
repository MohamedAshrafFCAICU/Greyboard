import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/course_detail.dart';
import '../../domain/entities/course_live_session.dart';
import '../utils/live_session_ui_helper.dart';
import 'live_session_pulse_dot.dart';

class LiveSessionCard extends StatefulWidget {
  final CourseDetail course;
  final CourseLiveSession session;
  final bool isBusy;
  final VoidCallback onJoin;
  final VoidCallback onStart;
  final VoidCallback onEnd;
  final VoidCallback onDelete;
  final VoidCallback onViewViolations;

  const LiveSessionCard({
    super.key,
    required this.course,
    required this.session,
    required this.isBusy,
    required this.onJoin,
    required this.onStart,
    required this.onEnd,
    required this.onDelete,
    required this.onViewViolations,
  });

  @override
  State<LiveSessionCard> createState() => _LiveSessionCardState();
}

class _LiveSessionCardState extends State<LiveSessionCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final session = widget.session;
    final canManage = LiveSessionUiHelper.canManageSessions(widget.course);
    final canViewAlerts = LiveSessionUiHelper.canViewViolations(widget.course);
    final canJoin = LiveSessionUiHelper.canJoinSession(widget.course, session);
    final hasDescription =
        session.description != null && session.description!.trim().isNotEmpty;

    final statusVariant = switch (session.status) {
      LiveSessionStatus.live => AppStatusBadgeVariant.danger,
      LiveSessionStatus.scheduled => AppStatusBadgeVariant.info,
      LiveSessionStatus.ended => AppStatusBadgeVariant.neutral,
    };

    return AnimatedOpacity(
      opacity: widget.isBusy ? 0.55 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: widget.isBusy,
        child: AppContentCard(
          key: Key('live_session_card_${session.id}'),
          padding: const EdgeInsets.all(AppSpacing.md),
          borderColor: session.isLive
              ? theme.colorScheme.error.withValues(alpha: 0.45)
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: hasDescription
                    ? () => setState(() => _expanded = !_expanded)
                    : null,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (session.isLive)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.error.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusFull,
                                    ),
                                    border: Border.all(
                                      color: theme.colorScheme.error.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      LiveSessionPulseDot(
                                        color: theme.colorScheme.error,
                                        size: 7,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        l10n.liveSessionStatusLive,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: theme.colorScheme.error,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                AppStatusBadge(
                                  label:
                                      LiveSessionUiHelper.localizedStatusLabel(
                                        session.status,
                                        l10n,
                                      ),
                                  variant: statusVariant,
                                ),
                              if (session.isStrictProtected)
                                AppStatusBadge(
                                  label: l10n.liveSessionStrictProtectedBadge,
                                  icon: AppIcons.lock,
                                  variant: AppStatusBadgeVariant.warning,
                                )
                              else if (session.enableWatermark)
                                AppStatusBadge(
                                  label: l10n.liveSessionWatermarkBadge,
                                  icon: AppIcons.fingerprint,
                                  variant: AppStatusBadgeVariant.neutral,
                                ),
                            ],
                          ),
                        ),
                        if (hasDescription) ...[
                          const SizedBox(width: AppSpacing.xs),
                          AnimatedRotation(
                            turns: _expanded ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: Icon(
                              AppIcons.chevronDown,
                              size: 20,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      session.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasDescription)
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: AlignmentDirectional.topCenter,
                  child: ClipRect(
                    child: _expanded
                        ? Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: Text(
                              session.description!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                height: 1.4,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              _MetaTimestampRow(session: session, localeTag: localeTag),
              if (canJoin || canManage || canViewAlerts) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs + 2,
                  children: [
                    if (canJoin)
                      AppActionButton(
                        key: Key('live_session_join_${session.id}'),
                        label: widget.course.isInstructorOrCreator
                            ? (session.isLive
                                  ? l10n.liveSessionJoinRoomAction
                                  : l10n.liveSessionStartAndJoinAction)
                            : l10n.liveSessionJoinAction,
                        icon: AppIcons.liveSessions,
                        variant: AppButtonVariant.primary,
                        isFullWidth: false,
                        height: 40,
                        onPressed: widget.onJoin,
                      ),
                    if (canManage && session.isScheduled)
                      AppActionButton(
                        key: Key('live_session_start_${session.id}'),
                        label: l10n.liveSessionStartAction,
                        icon: AppIcons.playCircle,
                        variant: AppButtonVariant.secondary,
                        isFullWidth: false,
                        height: 40,
                        onPressed: widget.onStart,
                      ),
                    if (canManage && session.isLive)
                      AppActionButton(
                        key: Key('live_session_end_${session.id}'),
                        label: l10n.liveSessionEndAction,
                        icon: AppIcons.stopCircle,
                        variant: AppButtonVariant.danger,
                        isFullWidth: false,
                        height: 40,
                        onPressed: widget.onEnd,
                      ),
                    if (canViewAlerts)
                      AppActionButton(
                        key: Key('live_session_alerts_${session.id}'),
                        label: l10n.liveSessionAlertsCountAction(
                          session.violationCount,
                        ),
                        icon: AppIcons.securityAlert,
                        variant: AppButtonVariant.outline,
                        isFullWidth: false,
                        height: 40,
                        onPressed: widget.onViewViolations,
                      ),
                    if (canManage)
                      AppActionButton(
                        key: Key('live_session_delete_${session.id}'),
                        label: l10n.delete,
                        icon: AppIcons.trash,
                        variant: AppButtonVariant.danger,
                        isFullWidth: false,
                        height: 40,
                        onPressed: widget.onDelete,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaTimestampRow extends StatelessWidget {
  final CourseLiveSession session;
  final String localeTag;

  const _MetaTimestampRow({required this.session, required this.localeTag});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final items = <Widget>[];
    if (session.startedAtUtc != null) {
      items.add(
        _IconLabel(
          icon: AppIcons.clock,
          text: l10n.liveSessionStartedAtLabel(
            LiveSessionUiHelper.formatLocalDateTime(
              session.startedAtUtc!,
              localeTag,
            ),
          ),
          style: style,
        ),
      );
    } else if (session.scheduledAtUtc != null) {
      items.add(
        _IconLabel(
          icon: AppIcons.calendarFill,
          text: l10n.liveSessionScheduledAtLabel(
            LiveSessionUiHelper.formatLocalDateTime(
              session.scheduledAtUtc!,
              localeTag,
            ),
          ),
          style: style,
        ),
      );
    }
    if (session.endedAtUtc != null) {
      items.add(
        _IconLabel(
          icon: AppIcons.flag,
          text: l10n.liveSessionEndedAtLabel(
            LiveSessionUiHelper.formatLocalDateTime(
              session.endedAtUtc!,
              localeTag,
            ),
          ),
          style: style,
        ),
      );
    }

    if (items.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: AppSpacing.md, runSpacing: 4, children: items);
  }
}

class _IconLabel extends StatelessWidget {
  final IconData icon;
  final String text;
  final TextStyle? style;

  const _IconLabel({required this.icon, required this.text, this.style});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 5),
        Flexible(child: Text(text, style: style)),
      ],
    );
  }
}
