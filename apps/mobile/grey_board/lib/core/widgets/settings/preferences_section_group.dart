import 'package:material_ui/material_ui.dart';

import '../../auth/app_lock_cubit.dart';
import '../../di/injection_container.dart';
import '../../services/i_notification_service.dart';
import '../../services/storage_service.dart';
import '../../theme/theme.dart';
import 'appearance_card.dart';
import 'biometric_lock_card.dart';
import 'notifications_preference_card.dart';

/// Shared preferences section rendering [AppearanceCard] (theme & inline
/// language toggle), plus optionally [BiometricLockCard] and
/// [NotificationsPreferenceCard] when their services are registered in DI.
class PreferencesSectionGroup extends StatefulWidget {
  const PreferencesSectionGroup({super.key});

  @override
  State<PreferencesSectionGroup> createState() =>
      _PreferencesSectionGroupState();
}

class _PreferencesSectionGroupState extends State<PreferencesSectionGroup> {
  late bool _notificationsEnabled;
  bool _isUpdatingNotifications = false;

  @override
  void initState() {
    super.initState();
    _notificationsEnabled = sl.isRegistered<StorageService>()
        ? sl<StorageService>().areNotificationsEnabled()
        : true;
  }

  Future<bool> _handleNotificationsToggle(bool nextValue) async {
    if (_isUpdatingNotifications) return false;
    _isUpdatingNotifications = true;
    try {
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
    } finally {
      _isUpdatingNotifications = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasBiometricLock = sl.isRegistered<AppLockCubit>();
    final notificationService = sl.isRegistered<INotificationService>()
        ? sl<INotificationService>()
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
