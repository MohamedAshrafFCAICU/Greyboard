import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/app_lock_cubit.dart';
import '../l10n/l10n_extension.dart';
import '../theme/theme.dart';
import 'app_action_button.dart';
import 'app_dialog.dart';
import 'glass_container.dart';

/// Full-screen Liquid Glass barrier overlay shown when Biometric App Lock is active.
///
/// Renders primary biometric / PIN unlock plus optional secondary Account
/// Re-Sign-In Unlock via confirmation dialog when [onReSignIn] is supplied.
class BiometricLockOverlay extends StatefulWidget {
  final String? displayName;
  final String? subtitle;
  final bool isVerified;
  final VoidCallback? onUnlockOverride;
  final Future<void> Function()? onReSignIn;

  const BiometricLockOverlay({
    super.key,
    this.displayName,
    this.subtitle,
    this.isVerified = false,
    this.onUnlockOverride,
    this.onReSignIn,
  });

  @override
  State<BiometricLockOverlay> createState() => _BiometricLockOverlayState();
}

class _BiometricLockOverlayState extends State<BiometricLockOverlay> {
  bool _hasAutoPrompted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasAutoPrompted) {
        _hasAutoPrompted = true;
        _unlock();
      }
    });
  }

  void _unlock() {
    FocusScope.of(context).unfocus();
    if (widget.onUnlockOverride != null) {
      widget.onUnlockOverride!();
      return;
    }
    context.read<AppLockCubit>().authenticateAndUnlock(
      localizedReason: context.l10n.unlockAppPrompt,
    );
  }

  Future<void> _handleAccountReSignIn() async {
    FocusScope.of(context).unfocus();
    final confirmed = await AppDialog.confirm(
      context,
      title: context.l10n.signInWithAccountTitle,
      message: context.l10n.signInWithAccountConfirmMessage,
      confirmLabel: context.l10n.signOutAndSignIn,
      cancelLabel: context.l10n.cancel,
      isDestructive: true,
      icon: AppIcons.logout,
    );

    if (confirmed == true && mounted) {
      if (widget.onReSignIn != null) {
        await widget.onReSignIn!();
      }
      if (mounted) {
        context.read<AppLockCubit>().manualUnlock();
      }
    }
  }

  String _displayName(BuildContext context) {
    final name = widget.displayName?.trim() ?? '';
    if (name.isEmpty) return context.l10n.appName;
    return name;
  }

  String _initials(BuildContext context) {
    final name = _displayName(context);
    if (name.isEmpty) return 'G';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length > 1 && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}';
    }
    return name[0];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final isDark = theme.isDark;

    final barrierColor = isOled
        ? Colors.black.withValues(alpha: 0.92)
        : isDark
        ? Colors.black.withValues(alpha: 0.82)
        : Colors.white.withValues(alpha: 0.82);

    return PopScope(
      canPop: false,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            // Liquid Glass backdrop blur + tint barrier
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(color: barrierColor),
              ),
            ),

            // Central Card Container
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: GlassContainer(
                      borderRadius: 28,
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // App Branding Badge
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary.withValues(alpha: 0.12),
                              border: Border.all(
                                color: AppColors.primary.withValues(
                                  alpha: 0.25,
                                ),
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                AppIcons.shield,
                                size: 30,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // App Name
                          Text(
                            context.l10n.appName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          // User Avatar Circle
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.cardColor,
                                  border: Border.all(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.35,
                                    ),
                                    width: 2.0,
                                  ),
                                ),
                                child: ClipOval(
                                  child: Container(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      _initials(context),
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.isVerified)
                                PositionedDirectional(
                                  bottom: 0,
                                  end: 0,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: theme.cardColor,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      AppIcons.verified,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // User Identity
                          Text(
                            _displayName(context),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (widget.subtitle?.trim().isNotEmpty ?? false) ...[
                            const SizedBox(height: 2),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                widget.subtitle!.trim(),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.textTheme.bodySmall?.color,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),

                          Divider(color: theme.dividerColor, height: 1),
                          const SizedBox(height: AppSpacing.md),

                          // Lock Status Icon & Header
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primary.withValues(alpha: 0.10),
                            ),
                            child: const Icon(
                              AppIcons.lockFill,
                              size: 24,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          Text(
                            context.l10n.appLockedTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),

                          Text(
                            context.l10n.appLockedSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.textTheme.bodySmall?.color,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Primary Action: Unlock with Biometrics or Device PIN
                          AppActionButton(
                            label: context.l10n.unlockWithBiometrics,
                            leadingIcon: const Icon(
                              AppIcons.fingerprint,
                              size: 20,
                              color: Colors.white,
                            ),
                            onTap: _unlock,
                          ),

                          if (widget.onReSignIn != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            TextButton(
                              onPressed: _handleAccountReSignIn,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                              ),
                              child: Text(
                                context.l10n.accountReSignInUnlock,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
