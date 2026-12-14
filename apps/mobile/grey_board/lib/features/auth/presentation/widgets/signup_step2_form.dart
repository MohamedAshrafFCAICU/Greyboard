import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_date_picker_field.dart';
import '../../../../core/widgets/app_dropdown.dart';
import '../../../../core/widgets/app_responsive_field_pair.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';

/// Step 2 of registration: optional title & phone, date of birth, and country.
class SignupStep2Form extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController titleController;
  final TextEditingController phoneController;
  final FocusNode titleFocus;
  final FocusNode phoneFocus;
  final String selectedDialCode;
  final DateTime? selectedDob;
  final String? selectedCountry;
  final String? dobError;
  final String? countryError;
  final AuthState state;
  final bool isOrigin;
  final List<SelectionItem<String>> dialItems;
  final List<SelectionItem<String>> countryItems;
  final ValueChanged<String> onDialCodeChanged;
  final VoidCallback onPickDob;
  final ValueChanged<String> onCountryChanged;
  final VoidCallback onSubmit;
  final VoidCallback onBackStep;

  const SignupStep2Form({
    super.key,
    required this.formKey,
    required this.titleController,
    required this.phoneController,
    required this.titleFocus,
    required this.phoneFocus,
    required this.selectedDialCode,
    required this.selectedDob,
    required this.selectedCountry,
    required this.dobError,
    required this.countryError,
    required this.state,
    required this.isOrigin,
    required this.dialItems,
    required this.countryItems,
    required this.onDialCodeChanged,
    required this.onPickDob,
    required this.onCountryChanged,
    required this.onSubmit,
    required this.onBackStep,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideFields = constraints.maxWidth >= 520;

        return Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: titleController,
                focusNode: titleFocus,
                label: l10n.titleOptionalLabel,
                hintText: l10n.titleHint,
                enabled: !state.isSubmitting,
                textInputAction: TextInputAction.next,
                prefixIcon: const Icon(AppIcons.badge, size: 18),
                errorText: isOrigin ? state.firstFieldError('title') : null,
                onFieldSubmitted: (_) => phoneFocus.requestFocus(),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 132,
                    child: AppDropdown<String>(
                      label: l10n.phoneCodeLabel,
                      hintText: l10n.phoneCodeLabel,
                      value: selectedDialCode,
                      items: dialItems,
                      enabled: !state.isSubmitting,
                      onChanged: onDialCodeChanged,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppTextField(
                      controller: phoneController,
                      focusNode: phoneFocus,
                      label: l10n.phoneOptionalLabel,
                      hintText: l10n.phoneNumberHint,
                      enabled: !state.isSubmitting,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [
                        AutofillHints.telephoneNumberNational,
                      ],
                      prefixIcon: const Icon(AppIcons.phone, size: 18),
                      errorText: isOrigin
                          ? state.firstFieldError('phoneNumber')
                          : null,
                      onFieldSubmitted: (_) => onPickDob(),
                      validator: (v) =>
                          AuthConstants.validateOptionalPhone(v, l10n: l10n),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppResponsiveFieldPair(
                sideBySide: isWideFields,
                first: AppDatePickerField(
                  label: l10n.dateOfBirthLabel,
                  hint: l10n.selectDateHint,
                  selectedDate: selectedDob,
                  errorText:
                      dobError ??
                      (isOrigin ? state.firstFieldError('dateOfBirth') : null),
                  enabled: !state.isSubmitting,
                  onTap: onPickDob,
                ),
                second: AppDropdown<String>(
                  label: l10n.countryLabel,
                  hintText: l10n.selectCountryHint,
                  value: selectedCountry,
                  items: countryItems,
                  enabled: !state.isSubmitting,
                  errorText:
                      countryError ??
                      (isOrigin ? state.firstFieldError('country') : null),
                  onChanged: onCountryChanged,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppActionButton(
                label: l10n.createAccountAction,
                loadingLabel: l10n.creatingAccount,
                height: 52.0,
                borderRadius: 14.0,
                isLoading: state.isSubmitting,
                onPressed: state.isSubmitting ? null : onSubmit,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: state.isSubmitting ? null : onBackStep,
                child: Text(l10n.backStepAction),
              ),
            ],
          ),
        );
      },
    );
  }
}
