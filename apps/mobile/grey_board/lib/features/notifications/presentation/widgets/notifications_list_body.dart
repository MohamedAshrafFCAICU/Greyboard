import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/empty_state_indicator.dart';
import '../../domain/entities/app_notification.dart';
import '../bloc/notifications_state.dart';
import 'notification_item_tile.dart';
import 'notifications_skeleton.dart';

/// Shared scrollable notifications feed used by mobile, tablet, and desktop
/// responsive layouts with pull-to-refresh, skeletons, empty/error states, and
/// paginated load-more footer.
class NotificationsListBody extends StatelessWidget {
  final NotificationsState state;
  final EdgeInsetsGeometry padding;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;
  final ValueChanged<AppNotification> onNotificationTap;

  const NotificationsListBody({
    super.key,
    required this.state,
    required this.padding,
    required this.onRefresh,
    required this.onRetry,
    required this.onLoadMore,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (!state.hasVisibleContent &&
        (state.status == NotificationsStatus.initial ||
            state.status == NotificationsStatus.loading)) {
      return AppRefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          children: const [NotificationsSkeletonList(itemCount: 6)],
        ),
      );
    }

    if (!state.hasVisibleContent && state.status == NotificationsStatus.error) {
      return AppRefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          children: [
            const SizedBox(height: AppSpacing.xl),
            EmptyStateIndicator(
              icon: AppIcons.statusError,
              title: l10n.notificationsLoadErrorTitle,
              message: state.actionError ?? l10n.unexpectedError,
              actionText: l10n.retry,
              onAction: onRetry,
            ),
          ],
        ),
      );
    }

    if (state.notifications.isEmpty) {
      return AppRefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          children: [
            const SizedBox(height: AppSpacing.xl),
            EmptyStateIndicator(
              icon: AppIcons.notificationsOff,
              title: l10n.notificationsEmptyTitle,
              message: l10n.notificationsEmptySubtitle,
            ),
          ],
        ),
      );
    }

    final showFooter = state.hasMore || state.isLoadingMore;

    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        itemCount: state.notifications.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index == state.notifications.length) {
            if (showFooter) {
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: AppActionButton(
                  key: const Key('notifications_load_more_button'),
                  label: l10n.notificationsLoadMoreAction,
                  variant: AppButtonVariant.secondary,
                  isFullWidth: true,
                  isLoading: state.isLoadingMore,
                  onPressed: state.isLoadingMore ? null : onLoadMore,
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                l10n.notificationsAllCaughtUp,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }

          final item = state.notifications[index];
          return NotificationItemTile(
            notification: item,
            onTap: () => onNotificationTap(item),
          );
        },
      ),
    );
  }
}
