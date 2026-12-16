import 'package:material_ui/material_ui.dart';

import '../../../../../core/layout_manager/app_layout.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../domain/entities/app_notification.dart';
import '../../bloc/notifications_state.dart';
import '../notifications_list_body.dart';

/// Desktop / landscape-tablet (`>= 1024px`) centered `960dp` notifications layout.
class NotificationsDesktopLayout extends StatelessWidget {
  final NotificationsState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;
  final ValueChanged<AppNotification> onNotificationTap;

  const NotificationsDesktopLayout({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onRetry,
    required this.onLoadMore,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: NotificationsListBody(
          state: state,
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppLayout.subScreenBottomClearance(context),
          ),
          onRefresh: onRefresh,
          onRetry: onRetry,
          onLoadMore: onLoadMore,
          onNotificationTap: onNotificationTap,
        ),
      ),
    );
  }
}
