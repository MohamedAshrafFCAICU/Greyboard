import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../domain/entities/app_notification.dart';
import '../utils/notification_ui_helper.dart';

class NotificationItemTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const NotificationItemTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final icon = NotificationUiHelper.iconForType(notification.type);
    final isUnread = !notification.isRead;
    final relativeTime = NotificationUiHelper.formatRelativeTime(
      notification.createdOn,
      localeCode,
    );

    final bgColor = isUnread
        ? Color.alphaBlend(
            theme.colorScheme.primary.withValues(alpha: 0.045),
            theme.colorScheme.surfaceContainerLow,
          )
        : theme.colorScheme.surfaceContainerLowest;
    final borderColor = isUnread
        ? theme.colorScheme.primary.withValues(alpha: 0.35)
        : theme.colorScheme.outlineVariant;

    return AppContentCard(
      key: Key('notification_tile_${notification.id}'),
      padding: EdgeInsets.zero,
      color: bgColor,
      borderColor: borderColor,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              key: Key('notification_icon_badge_${notification.id}'),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Icon(icon, size: 18, color: theme.colorScheme.onSurface),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: isUnread
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '\u2066$relativeTime\u2069',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (isUnread) ...[
                        const SizedBox(width: AppSpacing.xs + 2),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (notification.message.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      notification.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                  if (notification.isSystem ||
                      notification.courseName.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs + 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (notification.isSystem) ...[
                          Icon(
                            AppIcons.systemAnnouncement,
                            size: 12,
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            notification.isSystem
                                ? l10n.notificationsSystemBadge
                                : l10n.notificationsCourseTag(
                                    notification.courseName,
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: notification.isSystem
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
