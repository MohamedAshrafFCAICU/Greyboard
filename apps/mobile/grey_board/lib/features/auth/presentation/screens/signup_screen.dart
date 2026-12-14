import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dropdown.dart';
import '../../../../core/widgets/app_inline_link.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';
import '../utils/auth_route_args.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/auth_header_badge.dart';
import '../widgets/components/signup_layouts.dart';
import '../widgets/password_requirements_checklist.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  /// Returns `true` when [fieldErrors] contains any Step-1 DTO key or ASP.NET
  /// Identity error code (`DuplicateUserName`, `DuplicateEmail`, `Password*`, etc.).
  static bool hasStep1FieldError(Map<String, List<String>> fieldErrors) {
    for (final entry in fieldErrors.entries) {
      if (entry.value.isEmpty) continue;
      final k = entry.key.trim().toLowerCase();
      if (k == 'firstname' ||
          k == 'lastname' ||
          k == 'username' ||
          k == 'email' ||
          k == 'password' ||
          k == 'confirmpassword' ||
          k == 'duplicateusername' ||
          k == 'duplicateemail' ||
          k == 'invalidusername' ||
          k == 'invalidemail' ||
          k.startsWith('password')) {
        return true;
      }
    }
    return false;
  }

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _titleController = TextEditingController();
  final _phoneController = TextEditingController();

  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _usernameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocus = FocusNode();
  final _titleFocus = FocusNode();
  final _phoneFocus = FocusNode();

  int _currentStep = 0;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _showPasswordHints = false;
  String _selectedDialCode = '+20';
  DateTime? _selectedDob;
  String? _selectedCountry;
  String? _dobError;
  String? _countryError;

  void _onPasswordFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _passwordFocusNode.addListener(_onPasswordFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthFeedbackCleared());
    });
  }

  @override
  void dispose() {
    _passwordFocusNode.removeListener(_onPasswordFocusChanged);
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _usernameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocus.dispose();
    _titleFocus.dispose();
    _phoneFocus.dispose();
    _scrollController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _titleController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_currentStep != step) {
      setState(() => _currentStep = step);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _handleBack() {
    if (_currentStep > 0) {
      _goToStep(0);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _advanceToStep2() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    final step1Valid = _step1FormKey.currentState?.validate() ?? false;
    if (!step1Valid) {
      setState(() => _showPasswordHints = true);
      return;
    }
    _goToStep(1);
  }

  Future<void> _pickDob() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final initial = _selectedDob ?? DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDob = picked;
        _dobError = AuthConstants.validateDateOfBirth(
          picked,
          l10n: context.l10n,
        );
      });
    }
  }

  void _submit() {
    HapticFeedback.lightImpact();
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final formValid = _step2FormKey.currentState?.validate() ?? false;
    final dobErr = AuthConstants.validateDateOfBirth(_selectedDob, l10n: l10n);
    final countryErr = (_selectedCountry == null || _selectedCountry!.isEmpty)
        ? l10n.validationCountryRequired
        : null;

    setState(() {
      _dobError = dobErr;
      _countryError = countryErr;
    });

    if (!formValid || dobErr != null || countryErr != null) return;

    TextInput.finishAutofillContext();
    final phone = AuthConstants.buildNormalizedFullPhone(
      dialCode: _selectedDialCode,
      rawLocalPhone: _phoneController.text,
    );

    context.read<AuthBloc>().add(
      AuthRegisterSubmitted(
        RegisterParams(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          username: _usernameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          confirmPassword: _confirmPasswordController.text,
          title: _titleController.text.trim().isEmpty
              ? null
              : _titleController.text.trim(),
          phoneNumber: phone,
          dateOfBirth: _selectedDob!,
          country: _selectedCountry!,
        ),
      ),
    );
  }

  String? _firstStepError(
    AuthState state,
    List<String> keys, {
    String? prefix,
  }) {
    for (final key in keys) {
      final msg = state.firstFieldError(key);
      if (msg != null) return msg;
    }
    if (prefix != null) {
      final p = prefix.toLowerCase();
      for (final entry in state.fieldErrors.entries) {
        if (entry.key.trim().toLowerCase().startsWith(p) &&
            entry.value.isNotEmpty) {
          return entry.value.first;
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isPairNames = width >= 340;
    final isWideFields = width >= 600;
    final isDesktop = width >= 1024;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return PopScope(
      canPop: _currentStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentStep > 0) {
          _goToStep(0);
        }
      },
      child: AuthAppShell(
        title: l10n.createAccountTitle,
        maxWidth: isDesktop ? 1140 : 660,
        useGlassCard: !isDesktop,
        onBack: _handleBack,
        scrollController: _scrollController,
        child: BlocConsumer<AuthBloc, AuthState>(
          listenWhen: (prev, curr) {
            if (curr.actionOrigin != AuthActionOrigin.register) {
              return false;
            }
            final newlyRegistered =
                curr.registeredEmail != null &&
                curr.registeredEmail!.isNotEmpty &&
                prev.registeredEmail != curr.registeredEmail;
            final newError =
                prev.actionTimestamp != curr.actionTimestamp &&
                ((curr.errorMessage != null && curr.errorMessage!.isNotEmpty) ||
                    curr.fieldErrors.isNotEmpty);
            return newlyRegistered || newError;
          },
          listener: (context, state) {
            if (ModalRoute.of(context)?.isCurrent != true) return;
            if (state.registeredEmail != null &&
                state.registeredEmail!.isNotEmpty) {
              SnackBarUtils.showSuccess(
                context,
                state.successMessage ?? l10n.checkYourEmailTitle,
              );
              context.pushReplacement(
                '/confirm-email',
                extra: ConfirmEmailRouteArgs(
                  identifier: state.registeredEmail!,
                  isIdentifierEmail: true,
                  initialCooldownSeconds: 60,
                ),
              );
              return;
            }
            if (SignupScreen.hasStep1FieldError(state.fieldErrors) &&
                _currentStep != 0) {
              setState(() => _showPasswordHints = true);
              _goToStep(0);
            }
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty) {
              SnackBarUtils.showError(context, state.errorMessage!);
            }
          },
          builder: (context, state) {
            final isOrigin = state.actionOrigin == AuthActionOrigin.register;
            final registeredEmail = isOrigin ? state.registeredEmail : null;

            if (registeredEmail != null && registeredEmail.isNotEmpty) {
              final successCard = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppHeaderBadge.success(),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.checkYourEmailTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.registrationSuccessBody(registeredEmail),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppActionButton(
                    label: l10n.enterConfirmationCodeAction,
                    height: 52.0,
                    borderRadius: 14.0,
                    onPressed: () => context.push(
                      '/confirm-email',
                      extra: ConfirmEmailRouteArgs(
                        identifier: registeredEmail,
                        isIdentifierEmail: true,
                        initialCooldownSeconds: 60,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppActionButton(
                    label: l10n.backToLoginAction,
                    variant: AppButtonVariant.outline,
                    height: 52.0,
                    borderRadius: 14.0,
                    onPressed: () => context.go('/login'),
                  ),
                ],
              );

              return isDesktop
                  ? GlassContainer(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: successCard,
                    )
                  : successCard;
            }

            final countryItems = AuthConstants.validCountries
                .map((c) => SelectionItem<String>(value: c, label: c))
                .toList(growable: false);
            final dialItems = AuthConstants.phoneDialCodes
                .map(
                  (d) => SelectionItem<String>(
                    value: d.dialCode,
                    label: d.displayLabel,
                  ),
                )
                .toList(growable: false);

            final passwordError = isOrigin
                ? _firstStepError(state, const ['password'], prefix: 'password')
                : null;

            final step1Form = KeyedSubtree(
              key: const ValueKey('signup_step_1'),
              child: Form(
                key: _step1FormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ResponsivePair(
                      sideBySide: isPairNames,
                      first: AppTextField(
                        controller: _firstNameController,
                        focusNode: _firstNameFocus,
                        label: l10n.firstNameLabel,
                        hintText: l10n.firstNameHint,
                        enabled: !state.isSubmitting,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.givenName],
                        errorText: isOrigin
                            ? _firstStepError(state, const ['firstName'])
                            : null,
                        onFieldSubmitted: (_) => _lastNameFocus.requestFocus(),
                        validator: (v) => AuthConstants.validateName(
                          v,
                          isFirstName: true,
                          l10n: l10n,
                        ),
                      ),
                      second: AppTextField(
                        controller: _lastNameController,
                        focusNode: _lastNameFocus,
                        label: l10n.lastNameLabel,
                        hintText: l10n.lastNameHint,
                        enabled: !state.isSubmitting,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.familyName],
                        errorText: isOrigin
                            ? _firstStepError(state, const ['lastName'])
                            : null,
                        onFieldSubmitted: (_) => _usernameFocus.requestFocus(),
                        validator: (v) => AuthConstants.validateName(
                          v,
                          isFirstName: false,
                          l10n: l10n,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ResponsivePair(
                      sideBySide: isWideFields,
                      first: AppTextField(
                        controller: _usernameController,
                        focusNode: _usernameFocus,
                        label: l10n.usernameLabel,
                        hintText: l10n.usernameHint,
                        enabled: !state.isSubmitting,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newUsername],
                        prefixIcon: const Icon(AppIcons.profileFill, size: 18),
                        errorText: isOrigin
                            ? _firstStepError(state, const [
                                'username',
                                'duplicateUserName',
                                'invalidUserName',
                              ])
                            : null,
                        onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                        validator: (v) =>
                            AuthConstants.validateUsername(v, l10n: l10n),
                      ),
                      second: AppTextField(
                        controller: _emailController,
                        focusNode: _emailFocus,
                        label: l10n.emailLabel,
                        hintText: l10n.emailHint,
                        enabled: !state.isSubmitting,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        prefixIcon: const Icon(AppIcons.email, size: 18),
                        errorText: isOrigin
                            ? _firstStepError(state, const [
                                'email',
                                'duplicateEmail',
                                'invalidEmail',
                              ])
                            : null,
                        onFieldSubmitted: (_) =>
                            _passwordFocusNode.requestFocus(),
                        validator: (v) =>
                            AuthConstants.validateEmail(v, l10n: l10n),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (isWideFields) ...[
                      _ResponsivePair(
                        sideBySide: true,
                        first: AppTextField(
                          controller: _passwordController,
                          focusNode: _passwordFocusNode,
                          label: l10n.passwordLabel,
                          hintText: l10n.passwordHint,
                          enabled: !state.isSubmitting,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          prefixIcon: const Icon(AppIcons.lock, size: 18),
                          errorText: passwordError,
                          onChanged: (_) => setState(() {}),
                          onFieldSubmitted: (_) =>
                              _confirmPasswordFocus.requestFocus(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? AppIcons.passwordHidden
                                  : AppIcons.passwordVisible,
                              size: 18,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                          validator: (v) =>
                              AuthConstants.validatePassword(v, l10n: l10n),
                        ),
                        second: AppTextField(
                          controller: _confirmPasswordController,
                          focusNode: _confirmPasswordFocus,
                          label: l10n.confirmPasswordLabel,
                          hintText: l10n.confirmPasswordHint,
                          enabled: !state.isSubmitting,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.newPassword],
                          prefixIcon: const Icon(AppIcons.lock, size: 18),
                          errorText: isOrigin
                              ? _firstStepError(state, const [
                                  'confirmPassword',
                                ])
                              : null,
                          onFieldSubmitted: (_) => _advanceToStep2(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? AppIcons.passwordHidden
                                  : AppIcons.passwordVisible,
                              size: 18,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                          validator: (v) =>
                              AuthConstants.validateConfirmPassword(
                                v,
                                password: _passwordController.text,
                                l10n: l10n,
                              ),
                        ),
                      ),
                      PasswordRequirementsChecklist(
                        password: _passwordController.text,
                        isExpanded:
                            _passwordFocusNode.hasFocus ||
                            _passwordController.text.isNotEmpty ||
                            _showPasswordHints ||
                            passwordError != null,
                      ),
                    ] else ...[
                      AppTextField(
                        controller: _passwordController,
                        focusNode: _passwordFocusNode,
                        label: l10n.passwordLabel,
                        hintText: l10n.passwordHint,
                        enabled: !state.isSubmitting,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        prefixIcon: const Icon(AppIcons.lock, size: 18),
                        errorText: passwordError,
                        onChanged: (_) => setState(() {}),
                        onFieldSubmitted: (_) =>
                            _confirmPasswordFocus.requestFocus(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? AppIcons.passwordHidden
                                : AppIcons.passwordVisible,
                            size: 18,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                        validator: (v) =>
                            AuthConstants.validatePassword(v, l10n: l10n),
                      ),
                      PasswordRequirementsChecklist(
                        password: _passwordController.text,
                        isExpanded:
                            _passwordFocusNode.hasFocus ||
                            _passwordController.text.isNotEmpty ||
                            _showPasswordHints ||
                            passwordError != null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _confirmPasswordController,
                        focusNode: _confirmPasswordFocus,
                        label: l10n.confirmPasswordLabel,
                        hintText: l10n.confirmPasswordHint,
                        enabled: !state.isSubmitting,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        prefixIcon: const Icon(AppIcons.lock, size: 18),
                        errorText: isOrigin
                            ? _firstStepError(state, const ['confirmPassword'])
                            : null,
                        onFieldSubmitted: (_) => _advanceToStep2(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm
                                ? AppIcons.passwordHidden
                                : AppIcons.passwordVisible,
                            size: 18,
                          ),
                          onPressed: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                        ),
                        validator: (v) => AuthConstants.validateConfirmPassword(
                          v,
                          password: _passwordController.text,
                          l10n: l10n,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppActionButton(
                      label: l10n.continueAction,
                      height: 52.0,
                      borderRadius: 14.0,
                      onPressed: state.isSubmitting ? null : _advanceToStep2,
                    ),
                  ],
                ),
              ),
            );

            final step2Form = KeyedSubtree(
              key: const ValueKey('signup_step_2'),
              child: Form(
                key: _step2FormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      controller: _titleController,
                      focusNode: _titleFocus,
                      label: l10n.titleOptionalLabel,
                      hintText: l10n.titleHint,
                      enabled: !state.isSubmitting,
                      textInputAction: TextInputAction.next,
                      prefixIcon: const Icon(AppIcons.badge, size: 18),
                      errorText: isOrigin
                          ? state.firstFieldError('title')
                          : null,
                      onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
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
                            value: _selectedDialCode,
                            items: dialItems,
                            enabled: !state.isSubmitting,
                            onChanged: (val) =>
                                setState(() => _selectedDialCode = val),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: AppTextField(
                            controller: _phoneController,
                            focusNode: _phoneFocus,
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
                            onFieldSubmitted: (_) => _pickDob(),
                            validator: (v) =>
                                AuthConstants.validateOptionalPhone(
                                  v,
                                  l10n: l10n,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ResponsivePair(
                      sideBySide: isWideFields,
                      first: _DobPickerField(
                        label: l10n.dateOfBirthLabel,
                        hint: l10n.selectDateHint,
                        selectedDate: _selectedDob,
                        errorText:
                            _dobError ??
                            (isOrigin
                                ? state.firstFieldError('dateOfBirth')
                                : null),
                        enabled: !state.isSubmitting,
                        onTap: _pickDob,
                      ),
                      second: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppDropdown<String>(
                            label: l10n.countryLabel,
                            hintText: l10n.selectCountryHint,
                            value: _selectedCountry,
                            items: countryItems,
                            enabled: !state.isSubmitting,
                            onChanged: (val) => setState(() {
                              _selectedCountry = val;
                              _countryError = null;
                            }),
                          ),
                          if (_countryError != null ||
                              (isOrigin &&
                                  state.firstFieldError('country') !=
                                      null)) ...[
                            const SizedBox(height: 6),
                            Text(
                              _countryError ??
                                  state.firstFieldError('country')!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppActionButton(
                      label: l10n.createAccountAction,
                      loadingLabel: l10n.creatingAccount,
                      height: 52.0,
                      borderRadius: 14.0,
                      isLoading: state.isSubmitting,
                      onPressed: state.isSubmitting ? null : _submit,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: state.isSubmitting ? null : () => _goToStep(0),
                      child: Text(l10n.backStepAction),
                    ),
                  ],
                ),
              ),
            );

            final formContent = AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.createAccountTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.createAccountSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _SignupStepProgressBar(
                    currentStep: _currentStep,
                    stepText: l10n.signupStepIndicator(_currentStep + 1, 2),
                    stepTitle: _currentStep == 0
                        ? l10n.signupStep1Title
                        : l10n.signupStep2Title,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      final isIncomingStep2 =
                          child.key == const ValueKey('signup_step_2');
                      final dx = isIncomingStep2
                          ? (isRtl ? -0.06 : 0.06)
                          : (isRtl ? 0.06 : -0.06);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(dx, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _currentStep == 0 ? step1Form : step2Form,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: AppInlineLink(
                      prompt: l10n.alreadyHaveAccountPrompt,
                      actionLabel: l10n.login,
                      onTap: state.isSubmitting
                          ? null
                          : () => context.go('/login'),
                    ),
                  ),
                ],
              ),
            );

            return AdaptiveLayoutManager(
              mobileLayout: (_) => SignupMobileLayout(formContent: formContent),
              tabletLayout: (_) => SignupTabletLayout(formContent: formContent),
              desktopLayout: (_) => SignupDesktopLayout(
                heroPanel: AuthDesktopHeroPanel(
                  title: l10n.createAccountTitle,
                  subtitle: l10n.createAccountSubtitle,
                ),
                formContent: GlassContainer(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: formContent,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SignupStepProgressBar extends StatelessWidget {
  final int currentStep;
  final String stepText;
  final String stepTitle;

  const _SignupStepProgressBar({
    required this.currentStep,
    required this.stepText,
    required this.stepTitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.primary;
    final trackColor = theme.isOled
        ? AppColors.oledBorder
        : theme.dividerColor.withValues(alpha: 0.8);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                decoration: BoxDecoration(
                  color: currentStep >= 1 ? activeColor : trackColor,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Row(
          children: [
            Text(
              stepText,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '•',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                stepTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.0,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ResponsivePair extends StatelessWidget {
  final bool sideBySide;
  final Widget first;
  final Widget second;

  const _ResponsivePair({
    required this.sideBySide,
    required this.first,
    required this.second,
  });

  @override
  Widget build(BuildContext context) {
    if (!sideBySide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: AppSpacing.md),
          second,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: second),
      ],
    );
  }
}

class _DobPickerField extends StatelessWidget {
  final String label;
  final String hint;
  final DateTime? selectedDate;
  final String? errorText;
  final bool enabled;
  final VoidCallback onTap;

  const _DobPickerField({
    required this.label,
    required this.hint,
    required this.selectedDate,
    required this.errorText,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOled = theme.isOled;
    final isDark = theme.isDark;
    final fill = isOled
        ? AppColors.oledInputFill
        : (isDark
              ? theme.colorScheme.surfaceContainer
              : AppColors.lightInputFill);
    final borderColor = errorText != null
        ? theme.colorScheme.error
        : (isOled
              ? AppColors.oledBorder
              : (isDark ? theme.colorScheme.outline : AppColors.lightBorder));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w500,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(14.0),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52.0),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14.0,
            ),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: borderColor),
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
                    selectedDate != null
                        ? '\u2066${AuthConstants.formatIsoDate(selectedDate!)}\u2069'
                        : hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 15.5,
                      color: selectedDate != null
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
