import 'package:material_ui/material_ui.dart';

import '../../../../core/auth/app_lock_cubit.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/services/i_notification_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/settings/appearance_card.dart';
import '../../../../core/widgets/settings/biometric_lock_card.dart';
import '../../../../core/widgets/settings/notifications_preference_card.dart';

/// Starter settings showcase wiring the 6-theme [AppearanceCard],
/// [BiometricLockCard] (Plug-in B), and [NotificationsPreferenceCard] (Plug-in C).
///
/// Each optional plug-in card is guarded with `sl.isRegistered<...>()` so
/// deleting an unused plug-in never breaks this screen.
class SettingsPlaceholderScreen extends StatefulWidget {
  const SettingsPlaceholderScreen({super.key});

  @override
  State<SettingsPlaceholderScreen> createState() =>
      _SettingsPlaceholderScreenState();
}

class _SettingsPlaceholderScreenState extends State<SettingsPlaceholderScreen> {
  late bool _notificationsEnabled;

  @override
  void initState() {
    super.initState();
    _notificationsEnabled = sl.isRegistered<StorageService>()
        ? sl<StorageService>().areNotificationsEnabled()
        : true;
  }

  Future<bool> _handleNotificationsToggle(bool nextValue) async {
    if (nextValue && sl.isRegistered<INotificationService>()) {
      final granted = await sl<INotificationService>().requestPermission();
      if (!granted) {
        return false;
      }
    }
    if (sl.isRegistered<StorageService>()) {
      await sl<StorageService>().setNotificationsEnabled(nextValue);
    }
    if (mounted) {
      setState(() => _notificationsEnabled = nextValue);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final hasBiometricLock = sl.isRegistered<AppLockCubit>();
    final notificationService = sl.isRegistered<INotificationService>()
        ? sl<INotificationService>()
        : null;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppLayout.bottomShellClearance(context),
      ),
      children: [
        const AppearanceCard(),
        if (hasBiometricLock) ...[
          const SizedBox(height: AppSpacing.md),
          const BiometricLockCard(),
        ],
        if (notificationService != null) ...[
          const SizedBox(height: AppSpacing.md),
          NotificationsPreferenceCard(
            isEnabled: _notificationsEnabled,
            notificationService: notificationService,
            onToggle: _handleNotificationsToggle,
            onOpenSettings: () =>
                notificationService.openNotificationSettings(),
          ),
        ],
      ],
    );
  }
}
