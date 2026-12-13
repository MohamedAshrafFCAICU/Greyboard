import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../domain/entities/social_auth_provider_type.dart';

/// Google (`provider: 2`) and Microsoft (`provider: 1`) SSO action buttons,
/// rendered side-by-side by default and stacked vertically below `300dp`.
class SocialAuthButtons extends StatelessWidget {
  final bool isDisabled;
  final SocialAuthProviderType? loadingProvider;
  final ValueChanged<SocialAuthProviderType> onProviderSelected;

  const SocialAuthButtons({
    required this.isDisabled,
    required this.loadingProvider,
    required this.onProviderSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    final googleButton = _SsoButton(
      label: l10n.ssoGoogleShort,
      assetPath: AppAssets.googleLogo,
      isLoading: loadingProvider == SocialAuthProviderType.google,
      isDisabled: isDisabled,
      onPressed: () => onProviderSelected(SocialAuthProviderType.google),
    );

    final microsoftButton = _SsoButton(
      label: l10n.ssoMicrosoftShort,
      assetPath: AppAssets.microsoftLogo,
      isLoading: loadingProvider == SocialAuthProviderType.microsoft,
      isDisabled: isDisabled,
      onPressed: () => onProviderSelected(SocialAuthProviderType.microsoft),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: theme.dividerColor)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                l10n.orContinueWith,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(child: Divider(color: theme.dividerColor)),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 300) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  googleButton,
                  const SizedBox(height: AppSpacing.sm + 2),
                  microsoftButton,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: googleButton),
                const SizedBox(width: AppSpacing.sm + 4),
                Expanded(child: microsoftButton),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SsoButton extends StatelessWidget {
  final String label;
  final String assetPath;
  final bool isLoading;
  final bool isDisabled;
  final VoidCallback onPressed;

  const _SsoButton({
    required this.label,
    required this.assetPath,
    required this.isLoading,
    required this.isDisabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppActionButton(
      key: ValueKey('sso_$label'),
      label: label,
      variant: AppButtonVariant.outline,
      height: 52.0,
      borderRadius: 14.0,
      color: theme.colorScheme.onSurface,
      isLoading: isLoading,
      leadingIcon: SvgPicture.asset(assetPath, width: 20, height: 20),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 4),
      textStyle: TextStyle(
        color: isDisabled
            ? theme.colorScheme.onSurfaceVariant
            : theme.colorScheme.onSurface,
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
      onPressed: isDisabled ? null : onPressed,
    );
  }
}
