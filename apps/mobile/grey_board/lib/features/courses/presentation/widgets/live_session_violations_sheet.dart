import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../../../core/widgets/app_loading_status_view.dart';
import '../../../../core/widgets/app_modal_bottom_sheet.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/course_live_session.dart';
import '../bloc/course_live_sessions_bloc.dart';
import '../bloc/course_live_sessions_event.dart';
import '../bloc/course_live_sessions_state.dart';
import '../utils/live_session_ui_helper.dart';

class LiveSessionViolationsSheet extends StatelessWidget {
  final CourseLiveSession session;
  final CourseLiveSessionsBloc bloc;

  const LiveSessionViolationsSheet({
    super.key,
    required this.session,
    required this.bloc,
  });

  static Future<void> show(
    BuildContext context, {
    required CourseLiveSession session,
    required CourseLiveSessionsBloc bloc,
  }) {
    bloc.add(CourseLiveSessionViolationsRequested(session.id));
    return showAppModalBottomSheet<void>(
      context: context,
      builder: (ctx) =>
          LiveSessionViolationsSheet(session: session, bloc: bloc),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    return AppBottomSheetSurface(
      maxHeightFactor: 0.85,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(AppIcons.clear, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.liveSessionViolationsSheetTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        session.title,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('live_session_violations_refresh'),
                  tooltip: l10n.retry,
                  icon: const Icon(AppIcons.refresh, size: 20),
                  onPressed: () => bloc.add(
                    CourseLiveSessionViolationsRequested(
                      session.id,
                      forceRefresh: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: BlocBuilder<CourseLiveSessionsBloc, CourseLiveSessionsState>(
              bloc: bloc,
              builder: (context, state) {
                final isLoading =
                    state.loadingViolationsSessionId == session.id;
                final items = state.violationsBySession[session.id];
                final error = state.violationsError;

                if (isLoading && (items == null || items.isEmpty)) {
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: AppLayout.bottomSheetClearance(context),
                    ),
                    child: AppLoadingStatusView(
                      message: l10n.liveSessionViolationsLoading,
                      icon: AppIcons.securityAlert,
                    ),
                  );
                }

                if (error != null && (items == null || items.isEmpty)) {
                  return Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppLayout.bottomSheetClearance(context),
                    ),
                    child: EmptyStateIndicator(
                      icon: AppIcons.statusError,
                      title: l10n.liveSessionViolationsLoadErrorTitle,
                      message: error,
                      actionText: l10n.retry,
                      onAction: () => bloc.add(
                        CourseLiveSessionViolationsRequested(
                          session.id,
                          forceRefresh: true,
                        ),
                      ),
                    ),
                  );
                }

                if (items == null || items.isEmpty) {
                  return Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppLayout.bottomSheetClearance(context),
                    ),
                    child: EmptyStateIndicator(
                      icon: AppIcons.verified,
                      title: l10n.liveSessionViolationsEmptyTitle,
                      message: l10n.liveSessionViolationsEmptyMessage,
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppLayout.bottomSheetClearance(context),
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (_, index) {
                    final v = items[index];
                    return AppContentCard(
                      key: Key('live_violation_row_${v.id}'),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  v.userFullName,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              AppStatusBadge(
                                label: '\u2066${v.clientPlatform}\u2069',
                                variant: AppStatusBadgeVariant.neutral,
                              ),
                            ],
                          ),
                          if (v.studentIdInCourse != null &&
                              v.studentIdInCourse!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              l10n.liveSessionViolationStudentId(
                                v.studentIdInCourse!,
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xs),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: AppStatusBadge(
                              label: LiveSessionUiHelper.localizedViolationType(
                                v.violationType,
                                l10n,
                              ),
                              icon: AppIcons.securityAlert,
                              variant: AppStatusBadgeVariant.danger,
                            ),
                          ),
                          if (v.details.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs + 2),
                            Text(
                              v.details,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                                height: 1.4,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            LiveSessionUiHelper.formatLocalDateTime(
                              v.occurredAtUtc,
                              localeTag,
                            ),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
