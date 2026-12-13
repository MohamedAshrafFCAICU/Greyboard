import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/entities/password_policy_status.dart';

/// Compact mobile-native password strength bar and live 5-rule policy chips
/// rendered under Sign Up, Reset Password, and Complete Profile password inputs.
class PasswordRequirementsChecklist extends StatelessWidget {
  final String password;
  final bool isExpanded;

  const PasswordRequirementsChecklist({
    required this.password,
    this.isExpanded = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final shouldShow = isExpanded || password.isNotEmpty;
    final status = PasswordPolicyStatus.evaluate(password);

    final rules = <({String label, bool met})>[
      (label: l10n.passwordChipMinLength, met: status.hasMinLength),
      (label: l10n.passwordChipUppercase, met: status.hasUppercase),
      (label: l10n.passwordChipLowercase, met: status.hasLowercase),
      (label: l10n.passwordChipDigit, met: status.hasDigit),
      (label: l10n.passwordChipSpecial, met: status.hasSpecialChar),
    ];

    final metCount = rules.where((r) => r.met).length;
    final filledSegments = password.isEmpty
        ? 0
        : switch (metCount) {
            <= 2 => 1,
            3 => 2,
            4 => 3,
            _ => 4,
          };

    final (strengthLabel, strengthColor) = switch (filledSegments) {
      0 => ('', theme.colorScheme.onSurfaceVariant),
      1 => (l10n.passwordStrengthWeak, AppColors.danger),
      2 => (l10n.passwordStrengthFair, AppColors.warning),
      3 => (l10n.passwordStrengthGood, theme.colorScheme.primary),
      _ => (l10n.passwordStrengthStrong, AppColors.success),
    };

    final trackColor = theme.isOled
        ? AppColors.oledBorder
        : theme.dividerColor.withValues(alpha: 0.7);

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional.topStart,
      child: shouldShow
          ? AnimatedOpacity(
              opacity: 1.0,
              duration: const Duration(milliseconds: 180),
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              for (var i = 0; i < 4; i++) ...[
                                Expanded(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: i < filledSegments
                                          ? strengthColor
                                          : trackColor,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusFull,
                                      ),
                                    ),
                                  ),
                                ),
                                if (i < 3) const SizedBox(width: AppSpacing.xs),
                              ],
                            ],
                          ),
                        ),
                        if (strengthLabel.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            strengthLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: strengthColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final rule in rules)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: rule.met
                                  ? AppColors.success.withValues(alpha: 0.12)
                                  : theme.colorScheme.surfaceContainerHighest
                                        .withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusFull,
                              ),
                              border: Border.all(
                                color: rule.met
                                    ? AppColors.success.withValues(alpha: 0.55)
                                    : theme.dividerColor,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  rule.met
                                      ? AppIcons.checkmarkCircle
                                      : AppIcons.checkCircleOutline,
                                  size: 13,
                                  color: rule.met
                                      ? AppColors.success
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  rule.label,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 11,
                                    color: rule.met
                                        ? AppColors.success
                                        : theme.colorScheme.onSurfaceVariant,
                                    fontWeight: rule.met
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
