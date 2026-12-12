import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n_extension.dart';
import '../../services/i_notification_service.dart';
import '../../theme/theme.dart';
import '../app_content_card.dart';
import '../app_dialog.dart';

/// Settings card toggling notifications preference and OS notification permission.
class NotificationsPreferenceCard extends StatefulWidget {
  final bool? isEnabled;
  final INotificationService? notificationService;
  final FutureOr<bool> Function(bool enabled)? onToggle;
  final FutureOr<bool> Function()? onOpenSettings;

  const NotificationsPreferenceCard({
    super.key,
    this.isEnabled,
    this.notificationService,
    this.onToggle,
    this.onOpenSettings,
  });

  @override
  State<NotificationsPreferenceCard> createState() =>
      _NotificationsPreferenceCardState();
}

class _NotificationsPreferenceCardState
    extends State<NotificationsPreferenceCard> {
  bool _isUpdating = false;
  bool? _localFallbackEnabled;

  Future<void> _handleChanged(BuildContext context, bool nextValue) async {
    if (_isUpdating) return;
    setState(() => _isUpdating = true);

    try {
      bool applied = true;
      final customToggle = widget.onToggle;
      if (customToggle != null) {
        applied = await customToggle(nextValue);
      } else if (widget.notificationService != null && nextValue) {
        applied = await widget.notificationService!.requestPermission();
        if (applied) {
          _localFallbackEnabled = true;
        }
      } else {
        _localFallbackEnabled = nextValue;
      }

      if (!applied && nextValue && context.mounted) {
        final shouldOpenSettings = await AppDialog.confirm(
          context,
          title: context.l10n.notificationsPermissionDeniedTitle,
          message: context.l10n.notificationsPermissionDeniedMessage,
          confirmLabel: context.l10n.notificationsOpenSettingsAction,
          cancelLabel: context.l10n.cancel,
          icon: AppIcons.notifications,
        );
        if (shouldOpenSettings && context.mounted) {
          if (widget.onOpenSettings != null) {
            await widget.onOpenSettings!();
          } else {
            await widget.notificationService?.openNotificationSettings();
          }
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final effectiveEnabled = widget.isEnabled ?? _localFallbackEnabled ?? true;

    return AppContentCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: theme.colorScheme.secondary.withValues(
              alpha: isDark ? 0.18 : 0.12,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          child: Icon(
            effectiveEnabled
                ? AppIcons.notificationsFill
                : AppIcons.notifications,
            size: 18,
            color: theme.colorScheme.secondary,
          ),
        ),
        title: Text(
          context.l10n.notifications,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          context.l10n.notificationsDescription,
          style: TextStyle(
            fontSize: 12,
            color: theme.textTheme.bodySmall?.color,
          ),
        ),
        trailing: Switch.adaptive(
          key: const Key('profile_notifications_switch'),
          value: effectiveEnabled,
          onChanged: _isUpdating ? null : (val) => _handleChanged(context, val),
        ),
      ),
    );
  }
}
