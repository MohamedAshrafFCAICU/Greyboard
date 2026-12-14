import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/country_dial_constants.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_content_card.dart';
import '../../domain/entities/user_profile.dart';

/// Card displaying personal profile attributes (title, phone, DOB, country)
/// with an inline Edit Profile trigger.
class PersonalInfoCard extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEditTap;

  const PersonalInfoCard({
    super.key,
    required this.profile,
    required this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    final dobText = profile.dateOfBirth != null
        ? '\u2066${CountryDialConstants.formatIsoDate(profile.dateOfBirth!)}\u2069'
        : l10n.notSetLabel;
    final phoneText =
        (profile.phoneNumber != null && profile.phoneNumber!.trim().isNotEmpty)
        ? '\u2066${profile.phoneNumber!.trim()}\u2069'
        : l10n.notSetLabel;
    final countryText =
        (profile.country != null && profile.country!.trim().isNotEmpty)
        ? profile.country!.trim()
        : l10n.notSetLabel;
    final titleText =
        (profile.title != null && profile.title!.trim().isNotEmpty)
        ? profile.title!.trim()
        : l10n.notSetLabel;

    return AppContentCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                AppIcons.profileFill,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.personalInfoSectionTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('profile_edit_button'),
                onPressed: onEditTap,
                icon: const Icon(AppIcons.edit, size: 16),
                label: Text(l10n.editProfileAction),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(
            icon: AppIcons.badge,
            label: l10n.titleLabel,
            value: titleText,
            isPlaceholder:
                profile.title == null || profile.title!.trim().isEmpty,
          ),
          const Divider(height: AppSpacing.lg),
          _InfoRow(
            icon: AppIcons.phone,
            label: l10n.phoneLabel,
            value: phoneText,
            isPlaceholder:
                profile.phoneNumber == null ||
                profile.phoneNumber!.trim().isEmpty,
          ),
          const Divider(height: AppSpacing.lg),
          _InfoRow(
            icon: AppIcons.calendarFill,
            label: l10n.dateOfBirthLabel,
            value: dobText,
            isPlaceholder: profile.dateOfBirth == null,
          ),
          const Divider(height: AppSpacing.lg),
          _InfoRow(
            icon: AppIcons.public,
            label: l10n.countryLabel,
            value: countryText,
            isPlaceholder:
                profile.country == null || profile.country!.trim().isEmpty,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isPlaceholder;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isPlaceholder = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: isDark ? 0.55 : 0.72,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: isPlaceholder
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
