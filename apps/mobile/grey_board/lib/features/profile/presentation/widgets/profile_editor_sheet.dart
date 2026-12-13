import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/country_dial_constants.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/app_layout.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/arabic_number_utils.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dropdown.dart';
import '../../../../core/widgets/app_editor_sheet.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/i_profile_repository.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';

/// Modal bottom sheet for editing personal profile fields using [AppEditorSheet].
///
/// Opens via `useRootNavigator: true` with `BlocProvider.value`, submits
/// [ProfileUpdateSubmitted], pops itself on success, and renders inline field
/// errors (including `409 Conflict` on phone number) on failure.
class ProfileEditorSheet extends StatefulWidget {
  final UserProfile initialProfile;

  const ProfileEditorSheet({super.key, required this.initialProfile});

  static Future<void> show(
    BuildContext context, {
    required UserProfile profile,
  }) {
    final profileBloc = context.read<ProfileBloc>();
    return AppEditorSheet.show<void>(
      context: context,
      title: context.l10n.editProfileTitle,
      child: BlocProvider<ProfileBloc>.value(
        value: profileBloc,
        child: ProfileEditorSheet(initialProfile: profile),
      ),
    );
  }

  @override
  State<ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends State<ProfileEditorSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _titleController;
  late final TextEditingController _phoneController;

  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _titleFocus = FocusNode();
  final _phoneFocus = FocusNode();

  late String _selectedDialCode;
  late bool _hasUnlistedDialCode;
  DateTime? _selectedDob;
  String? _selectedCountry;
  String? _dobError;
  String? _countryError;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _firstNameController = TextEditingController(text: p.firstName);
    _lastNameController = TextEditingController(text: p.lastName);
    _titleController = TextEditingController(text: p.title ?? '');

    final splitPhone = CountryDialConstants.splitE164Phone(p.phoneNumber);
    _selectedDialCode = splitPhone.dialCode;
    _hasUnlistedDialCode = !splitPhone.isKnownDialCode;
    _phoneController = TextEditingController(text: splitPhone.localNumber);

    _selectedDob = p.dateOfBirth;
    _selectedCountry =
        (p.country != null &&
            CountryDialConstants.validCountries.contains(p.country))
        ? p.country
        : null;
  }

  @override
  void dispose() {
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _titleFocus.dispose();
    _phoneFocus.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _titleController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final initial = _selectedDob ?? DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDob = DateTime(picked.year, picked.month, picked.day);
        _dobError = CountryDialConstants.validateDateOfBirth(
          _selectedDob,
          l10n: context.l10n,
        );
      });
    }
  }

  void _submit() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final formValid = _formKey.currentState?.validate() ?? false;
    final dobErr = CountryDialConstants.validateDateOfBirth(
      _selectedDob,
      l10n: l10n,
    );
    final countryErr = (_selectedCountry == null || _selectedCountry!.isEmpty)
        ? l10n.validationCountryRequired
        : null;

    setState(() {
      _dobError = dobErr;
      _countryError = countryErr;
    });

    if (!formValid || dobErr != null || countryErr != null) return;

    TextInput.finishAutofillContext();
    final normalizedLocalPhone = ArabicNumberUtils.normalizePhoneOrIdDigits(
      _phoneController.text,
    ).trim();
    final fullPhone = normalizedLocalPhone.isEmpty
        ? null
        : CountryDialConstants.buildNormalizedFullPhone(
            dialCode: _selectedDialCode,
            rawLocalPhone: normalizedLocalPhone,
          );
    final cleanTitle = _titleController.text.trim();

    context.read<ProfileBloc>().add(
      ProfileUpdateSubmitted(
        UpdateProfileParams(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          title: cleanTitle.isEmpty ? null : cleanTitle,
          phoneNumber: fullPhone,
          dateOfBirth: _selectedDob!,
          country: _selectedCountry!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final dialItems = <SelectionItem<String>>[
      if (_hasUnlistedDialCode)
        const SelectionItem<String>(value: '', label: 'INTL (+)'),
      for (final option in CountryDialConstants.phoneDialCodes)
        SelectionItem<String>(
          value: option.dialCode,
          label: option.displayLabel,
        ),
    ];

    final countryItems = CountryDialConstants.validCountries
        .map((c) => SelectionItem<String>(value: c, label: c))
        .toList(growable: false);

    return BlocConsumer<ProfileBloc, ProfileState>(
      listenWhen: (prev, curr) =>
          curr.actionOrigin == ProfileActionOrigin.updateProfile &&
          prev.actionTimestamp != curr.actionTimestamp &&
          curr.actionTimestamp != null,
      listener: (context, state) {
        if (state.actionError != null && state.actionError!.isNotEmpty) {
          SnackBarUtils.showError(context, state.actionError!);
          return;
        }
        if (state.actionMessage != null) {
          SnackBarUtils.showSuccess(context, l10n.profileUpdatedToast);
          if (Navigator.of(context, rootNavigator: true).canPop()) {
            Navigator.of(context, rootNavigator: true).pop();
          }
        }
      },
      builder: (context, state) {
        final isOrigin =
            state.actionOrigin == ProfileActionOrigin.updateProfile;
        final isSaving = state.isSavingProfile;
        final dobErr =
            _dobError ??
            (isOrigin ? state.firstFieldError('dateOfBirth') : null);
        final countryErr =
            _countryError ??
            (isOrigin ? state.firstFieldError('country') : null);

        return SingleChildScrollView(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppLayout.bottomSheetClearance(context),
          ),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _firstNameController,
                          focusNode: _firstNameFocus,
                          label: l10n.firstNameLabel,
                          hintText: l10n.firstNameHint,
                          enabled: !isSaving,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.givenName],
                          errorText: isOrigin
                              ? state.firstFieldError('firstName')
                              : null,
                          onFieldSubmitted: (_) =>
                              _lastNameFocus.requestFocus(),
                          validator: (v) => CountryDialConstants.validateName(
                            v,
                            isFirstName: true,
                            l10n: l10n,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppTextField(
                          controller: _lastNameController,
                          focusNode: _lastNameFocus,
                          label: l10n.lastNameLabel,
                          hintText: l10n.lastNameHint,
                          enabled: !isSaving,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.familyName],
                          errorText: isOrigin
                              ? state.firstFieldError('lastName')
                              : null,
                          onFieldSubmitted: (_) => _titleFocus.requestFocus(),
                          validator: (v) => CountryDialConstants.validateName(
                            v,
                            isFirstName: false,
                            l10n: l10n,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _titleController,
                    focusNode: _titleFocus,
                    label: l10n.titleOptionalLabel,
                    hintText: l10n.titleHint,
                    enabled: !isSaving,
                    textInputAction: TextInputAction.next,
                    prefixIcon: const Icon(AppIcons.badge, size: 18),
                    errorText: isOrigin ? state.firstFieldError('title') : null,
                    onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
                    validator: (v) =>
                        CountryDialConstants.validateOptionalTitle(
                          v,
                          l10n: l10n,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 122,
                        child: AppDropdown<String>(
                          label: l10n.phoneCodeLabel,
                          hintText: '+20',
                          value: _selectedDialCode,
                          items: dialItems,
                          enabled: !isSaving,
                          onChanged: (val) => setState(() {
                            _selectedDialCode = val;
                          }),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppTextField(
                          controller: _phoneController,
                          focusNode: _phoneFocus,
                          label: l10n.phoneOptionalLabel,
                          hintText: l10n.phoneNumberHint,
                          enabled: !isSaving,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.telephoneNumber],
                          errorText: isOrigin
                              ? state.firstFieldError('phoneNumber')
                              : null,
                          onFieldSubmitted: (_) => _pickDob(),
                          validator: (v) =>
                              CountryDialConstants.validateOptionalPhone(
                                v,
                                l10n: l10n,
                                allowFullInternational:
                                    _selectedDialCode.isEmpty,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.dateOfBirthLabel,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.85,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      InkWell(
                        key: const Key('profile_editor_dob_picker'),
                        onTap: isSaving ? null : _pickDob,
                        borderRadius: BorderRadius.circular(14.0),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 52.0),
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 14.0,
                          ),
                          decoration: BoxDecoration(
                            color: theme.isOled
                                ? AppColors.oledInputFill
                                : (theme.isDark
                                      ? theme.colorScheme.surfaceContainer
                                      : AppColors.lightInputFill),
                            borderRadius: BorderRadius.circular(14.0),
                            border: Border.all(
                              color: dobErr != null
                                  ? theme.colorScheme.error
                                  : (theme.isOled
                                        ? AppColors.oledBorder
                                        : (theme.isDark
                                              ? theme.colorScheme.outline
                                              : AppColors.lightBorder)),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                AppIcons.calendarFill,
                                size: 18,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  _selectedDob != null
                                      ? '\u2066${CountryDialConstants.formatIsoDate(_selectedDob!)}\u2069'
                                      : l10n.selectDateHint,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontSize: 15.5,
                                    color: _selectedDob != null
                                        ? theme.colorScheme.onSurface
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (dobErr != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          dobErr,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppDropdown<String>(
                    triggerKey: const Key('profile_editor_country_dropdown'),
                    label: l10n.countryLabel,
                    hintText: l10n.selectCountryHint,
                    value: _selectedCountry,
                    items: countryItems,
                    enabled: !isSaving,
                    onChanged: (val) => setState(() {
                      _selectedCountry = val;
                      _countryError = null;
                    }),
                  ),
                  if (countryErr != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      countryErr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  AppActionButton(
                    key: const Key('profile_editor_save_button'),
                    label: l10n.saveChangesAction,
                    loadingLabel: l10n.savingChanges,
                    height: 52.0,
                    borderRadius: 14.0,
                    isLoading: isSaving,
                    onPressed: isSaving ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
