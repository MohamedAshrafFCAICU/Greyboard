import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../domain/entities/app_notification.dart';
import '../../bloc/notifications_state.dart';
import '../notifications_list_body.dart';

/// Mobile (`< 600px`) full-width notifications feed layout.
class NotificationsMobileLayout extends StatelessWidget {
  final NotificationsState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;
  final ValueChanged<AppNotification> onNotificationTap;

  const NotificationsMobileLayout({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onRetry,
    required this.onLoadMore,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return NotificationsListBody(
      state: state,
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppLayout.subScreenBottomClearance(context),
      ),
      onRefresh: onRefresh,
      onRetry: onRetry,
      onLoadMore: onLoadMore,
      onNotificationTap: onNotificationTap,
    );
  }
}
