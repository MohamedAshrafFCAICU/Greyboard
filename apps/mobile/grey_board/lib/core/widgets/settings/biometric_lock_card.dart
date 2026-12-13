import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/app_lock_cubit.dart';
import '../../auth/app_lock_state.dart';
import '../../l10n/l10n_extension.dart';
import '../../theme/theme.dart';
import '../../utils/snackbar_utils.dart';
import '../app_content_card.dart';
import '../app_status_badge.dart';

/// Card component allowing users to view hardware biometric availability and
/// toggle Biometric App Lock. Verifies biometrics before enabling/disabling.
class BiometricLockCard extends StatelessWidget {
  final bool? isHardwareAvailable;
  final bool? isEnabled;
  final ValueChanged<bool>? onToggle;

  const BiometricLockCard({
    super.key,
    this.isHardwareAvailable,
    this.isEnabled,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget buildCardContent(bool hardwareAvailable, bool enabled) {
      void notifyUnsupported() {
        SnackBarUtils.showWarning(
          context,
          context.l10n.biometricUnsupportedMessage,
        );
      }

      return AppContentCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          onTap: !hardwareAvailable ? notifyUnsupported : null,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(
                  alpha: isDark ? 0.18 : 0.12,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Icon(
                AppIcons.fingerprint,
                size: 20,
                color: theme.colorScheme.primary,
              ),
            ),
            title: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: 4,
              children: [
                Text(
                  context.l10n.biometricLockTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                AppStatusBadge(
                  label: !hardwareAvailable
                      ? context.l10n.statusUnavailable
                      : enabled
                      ? context.l10n.statusActive
                      : context.l10n.statusOff,
                  icon: !hardwareAvailable
                      ? AppIcons.statusError
                      : enabled
                      ? AppIcons.checkmarkCircle
                      : AppIcons.horizontalRule,
                  variant: !hardwareAvailable
                      ? AppStatusBadgeVariant.neutral
                      : enabled
                      ? AppStatusBadgeVariant.success
                      : AppStatusBadgeVariant.neutral,
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                !hardwareAvailable
                    ? context.l10n.biometricNotSupported
                    : context.l10n.biometricLockDescription,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
            ),
            trailing: !hardwareAvailable
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: notifyUnsupported,
                    child: const SizedBox(
                      width: 56,
                      height: 40,
                      child: Center(
                        child: IgnorePointer(
                          child: Switch.adaptive(value: false, onChanged: null),
                        ),
                      ),
                    ),
                  )
                : Switch.adaptive(
                    value: enabled,
                    onChanged: (val) async {
                      if (onToggle != null) {
                        onToggle!(val);
                      } else {
                        final cubit = context.read<AppLockCubit>();
                        final success = await cubit.setBiometricEnabled(
                          val,
                          localizedReason: context.l10n.biometricPromptReason,
                        );
                        if (!success && context.mounted) {
                          final error = cubit.state.errorMessage;
                          if (error != null && error.isNotEmpty) {
                            SnackBarUtils.showWarning(
                              context,
                              context.l10n.biometricEnrollmentRequiredMessage,
                            );
                          } else {
                            SnackBarUtils.showWarning(
                              context,
                              context.l10n.biometricAuthFailedMessage,
                            );
                          }
                        }
                      }
                    },
                  ),
          ),
        ),
      );
    }

    try {
      final cubit = BlocProvider.of<AppLockCubit>(context, listen: false);
      return BlocBuilder<AppLockCubit, AppLockState>(
        bloc: cubit,
        builder: (context, state) {
          final hardwareAvailable =
              isHardwareAvailable ?? state.isHardwareAvailable;
          final enabled = (isEnabled ?? state.isEnabled) && hardwareAvailable;
          return buildCardContent(hardwareAvailable, enabled);
        },
      );
    } catch (_) {
      final hardwareAvailable = isHardwareAvailable ?? false;
      final enabled = (isEnabled ?? false) && hardwareAvailable;
      return buildCardContent(hardwareAvailable, enabled);
    }
  }
}
