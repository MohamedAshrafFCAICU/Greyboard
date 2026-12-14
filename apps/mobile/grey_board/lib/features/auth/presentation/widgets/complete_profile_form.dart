import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_date_picker_field.dart';
import '../../../../core/widgets/app_dropdown.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../utils/auth_constants.dart';
import 'password_confirmation_fields.dart';

/// SSO onboarding form for completing username, password, date of birth, and
/// country of residence.
class CompleteProfileForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final FocusNode passwordFocusNode;
  final FocusNode confirmPasswordFocusNode;
  final DateTime? selectedDob;
  final String? selectedCountry;
  final String? dobError;
  final String? countryError;
  final String? usernameServerError;
  final String? passwordServerError;
  final String? confirmPasswordServerError;
  final bool showPasswordHints;
  final bool isSubmitting;
  final List<SelectionItem<String>> countryItems;
  final VoidCallback onPickDob;
  final ValueChanged<String> onCountryChanged;
  final VoidCallback onSubmit;
  final VoidCallback onUseAnotherAccount;

  const CompleteProfileForm({
    super.key,
    required this.formKey,
    required this.usernameController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.passwordFocusNode,
    required this.confirmPasswordFocusNode,
    required this.selectedDob,
    required this.selectedCountry,
    required this.dobError,
    required this.countryError,
    required this.usernameServerError,
    required this.passwordServerError,
    required this.confirmPasswordServerError,
    required this.showPasswordHints,
    required this.isSubmitting,
    required this.countryItems,
    required this.onPickDob,
    required this.onCountryChanged,
    required this.onSubmit,
    required this.onUseAnotherAccount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AutofillGroup(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.completeProfileTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.completeProfileSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: usernameController,
              label: l10n.usernameLabel,
              hintText: l10n.usernameHint,
              enabled: !isSubmitting,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newUsername],
              prefixIcon: const Icon(AppIcons.profileFill, size: 18),
              errorText: usernameServerError,
              onFieldSubmitted: (_) => passwordFocusNode.requestFocus(),
              validator: (v) => AuthConstants.validateUsername(v, l10n: l10n),
            ),
            const SizedBox(height: AppSpacing.md),
            PasswordConfirmationFields(
              passwordController: passwordController,
              confirmPasswordController: confirmPasswordController,
              passwordFocusNode: passwordFocusNode,
              confirmPasswordFocusNode: confirmPasswordFocusNode,
              passwordLabel: l10n.passwordLabel,
              passwordHint: l10n.passwordHint,
              confirmLabel: l10n.confirmPasswordLabel,
              confirmHint: l10n.confirmPasswordHint,
              enabled: !isSubmitting,
              showHints: showPasswordHints,
              passwordError: passwordServerError,
              confirmError: confirmPasswordServerError,
              onSubmitted: onPickDob,
            ),
            const SizedBox(height: AppSpacing.md),
            AppDatePickerField(
              label: l10n.dateOfBirthLabel,
              hint: l10n.selectDateHint,
              selectedDate: selectedDob,
              errorText: dobError,
              enabled: !isSubmitting,
              onTap: onPickDob,
            ),
            const SizedBox(height: AppSpacing.md),
            AppDropdown<String>(
              label: l10n.countryLabel,
              hintText: l10n.selectCountryHint,
              value: selectedCountry,
              items: countryItems,
              enabled: !isSubmitting,
              errorText: countryError,
              onChanged: onCountryChanged,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppActionButton(
              label: l10n.completeProfileAction,
              loadingLabel: l10n.completingProfile,
              height: 52.0,
              borderRadius: 14.0,
              isLoading: isSubmitting,
              onPressed: isSubmitting ? null : onSubmit,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: isSubmitting ? null : onUseAnotherAccount,
              child: Text(l10n.useAnotherAccountAction),
            ),
          ],
        ),
      ),
    );
  }
}
