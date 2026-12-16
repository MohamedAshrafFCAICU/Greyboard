import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/app_icons.dart';
import '../bloc/notifications_bloc.dart';
import '../bloc/notifications_state.dart';

/// Topbar notification bell with live unread badge count/dot.
class NotificationBellButton extends StatelessWidget {
  final NotificationsBloc bloc;
  final VoidCallback onPressed;

  const NotificationBellButton({
    super.key,
    required this.bloc,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return BlocSelector<NotificationsBloc, NotificationsState, int>(
      bloc: bloc,
      selector: (state) => state.unreadCount,
      builder: (context, unreadCount) {
        final hasUnread = unreadCount > 0;
        final badgeText = unreadCount > 9 ? '9+' : '$unreadCount';

        return Semantics(
          button: true,
          label: hasUnread
              ? l10n.notificationsUnreadSemantics(unreadCount)
              : l10n.notifications,
          child: IconButton(
            key: const Key('shell_notification_bell_button'),
            tooltip: l10n.notifications,
            onPressed: onPressed,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  hasUnread
                      ? AppIcons.notificationsFill
                      : AppIcons.notifications,
                  size: 20,
                ),
                if (hasUnread)
                  PositionedDirectional(
                    end: -6,
                    top: -5,
                    child: Container(
                      key: const Key('shell_notification_unread_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.scaffoldBackgroundColor,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '\u2066$badgeText\u2069',
                        style: TextStyle(
                          color: theme.colorScheme.onError,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
