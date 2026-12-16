import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/feature_sub_screen_shell.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../domain/entities/app_notification.dart';
import '../bloc/notifications_bloc.dart';
import '../bloc/notifications_event.dart';
import '../bloc/notifications_state.dart';
import '../utils/notification_ui_helper.dart';
import '../widgets/components/notifications_desktop_layout.dart';
import '../widgets/components/notifications_mobile_layout.dart';
import '../widgets/components/notifications_tablet_layout.dart';

/// Full-screen `/notifications` inbox with responsive layouts, pull-to-refresh,
/// `Mark all read`, paginated load-more, and course deep-link navigation.
class NotificationsScreen extends StatefulWidget {
  final NotificationsBloc? bloc;
  final ValueChanged<String>? onNavigateToRoute;

  const NotificationsScreen({super.key, this.bloc, this.onNavigateToRoute});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = _resolveBloc();
    _bloc.add(
      NotificationsLoadRequested(
        forceRefresh: true,
        silent: _bloc.state.hasVisibleContent,
      ),
    );
  }

  NotificationsBloc _resolveBloc() {
    if (widget.bloc != null) return widget.bloc!;
    try {
      return context.read<NotificationsBloc>();
    } catch (_) {
      return sl<NotificationsBloc>();
    }
  }

  Future<void> _handleRefresh() async {
    _bloc.add(const NotificationsLoadRequested(forceRefresh: true));
    try {
      await _bloc.stream
          .firstWhere((s) => s.status != NotificationsStatus.loading)
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Timed out or stream closed; RefreshIndicator settles cleanly.
    }
  }

  void _handleItemTap(AppNotification notification) {
    if (!notification.isRead) {
      _bloc.add(NotificationMarkedRead(notification.id));
    }

    final route = NotificationUiHelper.resolveRoute(notification);
    if (route == null) return;

    if (widget.onNavigateToRoute != null) {
      widget.onNavigateToRoute!(route);
      return;
    }

    if (GoRouter.maybeOf(context) != null) {
      context.go(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<NotificationsBloc, NotificationsState>(
      bloc: _bloc,
      listenWhen: (prev, curr) =>
          prev.actionTimestamp != curr.actionTimestamp &&
          (curr.actionMessage != null || curr.actionError != null),
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        if (state.actionMessage == 'marked_all_read') {
          SnackBarUtils.showSuccess(
            context,
            l10n.notificationsMarkedAllReadToast,
          );
        } else if (state.actionError != null && state.actionError!.isNotEmpty) {
          SnackBarUtils.showError(context, state.actionError!);
        }
        _bloc.add(const NotificationsFeedbackCleared());
      },
      builder: (context, state) {
        return FeatureSubScreenShell(
          isStandalone: true,
          enableScroll: false,
          title: l10n.notifications,
          titleIcon: AppIcons.notificationsFill,
          leadingActions: [
            TextButton(
              key: const Key('notifications_mark_all_read_button'),
              onPressed: (!state.hasUnread || state.isMarkingAllRead)
                  ? null
                  : () => _bloc.add(const NotificationsAllMarkedRead()),
              child: Text(l10n.notificationsMarkAllRead),
            ),
          ],
          body: AdaptiveLayoutManager(
            mobileLayout: (_) => NotificationsMobileLayout(
              state: state,
              onRefresh: _handleRefresh,
              onRetry: () => _bloc.add(
                const NotificationsLoadRequested(forceRefresh: true),
              ),
              onLoadMore: () =>
                  _bloc.add(const NotificationsLoadMoreRequested()),
              onNotificationTap: _handleItemTap,
            ),
            tabletLayout: (_) => NotificationsTabletLayout(
              state: state,
              onRefresh: _handleRefresh,
              onRetry: () => _bloc.add(
                const NotificationsLoadRequested(forceRefresh: true),
              ),
              onLoadMore: () =>
                  _bloc.add(const NotificationsLoadMoreRequested()),
              onNotificationTap: _handleItemTap,
            ),
            desktopLayout: (_) => NotificationsDesktopLayout(
              state: state,
              onRefresh: _handleRefresh,
              onRetry: () => _bloc.add(
                const NotificationsLoadRequested(forceRefresh: true),
              ),
              onLoadMore: () =>
                  _bloc.add(const NotificationsLoadMoreRequested()),
              onNotificationTap: _handleItemTap,
            ),
          ),
        );
      },
    );
  }
}
