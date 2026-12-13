import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_action_button.dart';
import '../../../../core/widgets/app_dropdown.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/components/auth_secondary_layouts.dart';
import '../widgets/password_requirements_checklist.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _showPasswordHints = false;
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
      context.read<AuthBloc>().add(const AuthCompleteProfileCheckRequested());
    });
  }

  @override
  void dispose() {
    _passwordFocusNode
      ..removeListener(_onPasswordFocusChanged)
      ..dispose();
    _confirmPasswordFocusNode.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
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
    final formValid = _formKey.currentState?.validate() ?? false;
    final dobErr = AuthConstants.validateDateOfBirth(_selectedDob, l10n: l10n);
    final countryErr = (_selectedCountry == null || _selectedCountry!.isEmpty)
        ? l10n.validationCountryRequired
        : null;

    setState(() {
      _dobError = dobErr;
      _countryError = countryErr;
      if (!formValid) {
        _showPasswordHints = true;
      }
    });

    if (!formValid || dobErr != null || countryErr != null) return;

    TextInput.finishAutofillContext();
    context.read<AuthBloc>().add(
      AuthCompleteProfileSubmitted(
        CompleteProfileParams(
          username: _usernameController.text.trim(),
          password: _passwordController.text,
          confirmPassword: _confirmPasswordController.text,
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
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final countryItems = AuthConstants.validCountries
        .map((c) => SelectionItem<String>(value: c, label: c))
        .toList(growable: false);

    return AuthAppShell(
      title: l10n.completeProfileTitle,
      showBackButton: false,
      maxWidth: isDesktop ? 1040 : 540,
      useGlassCard: !isDesktop,
      child: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (prev, curr) =>
            prev.actionTimestamp != curr.actionTimestamp &&
            curr.actionOrigin == AuthActionOrigin.completeProfile &&
            curr.errorMessage != null &&
            curr.errorMessage!.isNotEmpty,
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          SnackBarUtils.showError(context, state.errorMessage!);
        },
        builder: (context, state) {
          final isOrigin =
              state.actionOrigin == AuthActionOrigin.completeProfile;

          if (state.isCheckingProfile) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(l10n.checkingProfile, textAlign: TextAlign.center),
                ],
              ),
            );
          }

          final content = AutofillGroup(
            child: Form(
              key: _formKey,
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
                    controller: _usernameController,
                    label: l10n.usernameLabel,
                    hintText: l10n.usernameHint,
                    enabled: !state.isSubmitting,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newUsername],
                    prefixIcon: const Icon(AppIcons.profileFill, size: 18),
                    errorText: isOrigin
                        ? state.firstFieldError('username')
                        : null,
                    onFieldSubmitted: (_) => _passwordFocusNode.requestFocus(),
                    validator: (v) =>
                        AuthConstants.validateUsername(v, l10n: l10n),
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                    errorText: isOrigin
                        ? state.firstFieldError('password')
                        : null,
                    onChanged: (_) => setState(() {}),
                    onFieldSubmitted: (_) =>
                        _confirmPasswordFocusNode.requestFocus(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? AppIcons.passwordHidden
                            : AppIcons.passwordVisible,
                        size: 18,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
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
                        (isOrigin && state.firstFieldError('password') != null),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _confirmPasswordController,
                    focusNode: _confirmPasswordFocusNode,
                    label: l10n.confirmPasswordLabel,
                    hintText: l10n.confirmPasswordHint,
                    enabled: !state.isSubmitting,
                    obscureText: _obscureConfirm,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    prefixIcon: const Icon(AppIcons.lock, size: 18),
                    errorText: isOrigin
                        ? state.firstFieldError('confirmPassword')
                        : null,
                    onFieldSubmitted: (_) => _pickDob(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? AppIcons.passwordHidden
                            : AppIcons.passwordVisible,
                        size: 18,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                    validator: (v) => AuthConstants.validateConfirmPassword(
                      v,
                      password: _passwordController.text,
                      l10n: l10n,
                    ),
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
                        onTap: state.isSubmitting ? null : _pickDob,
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
                              color:
                                  (_dobError ??
                                          (isOrigin
                                              ? state.firstFieldError(
                                                  'dateOfBirth',
                                                )
                                              : null)) !=
                                      null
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
                                      ? '\u2066${AuthConstants.formatIsoDate(_selectedDob!)}\u2069'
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
                      if (_dobError != null ||
                          (isOrigin &&
                              state.firstFieldError('dateOfBirth') !=
                                  null)) ...[
                        const SizedBox(height: 6),
                        Text(
                          _dobError ?? state.firstFieldError('dateOfBirth')!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                          state.firstFieldError('country') != null)) ...[
                    const SizedBox(height: 6),
                    Text(
                      _countryError ?? state.firstFieldError('country')!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  AppActionButton(
                    label: l10n.completeProfileAction,
                    loadingLabel: l10n.completingProfile,
                    height: 52.0,
                    borderRadius: 14.0,
                    isLoading: state.isSubmitting && isOrigin,
                    onPressed: state.isSubmitting ? null : _submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: state.isSubmitting
                        ? null
                        : () => context.read<AuthBloc>().add(
                            const AuthLogoutRequested(),
                          ),
                    child: Text(l10n.useAnotherAccountAction),
                  ),
                ],
              ),
            ),
          );

          return AdaptiveLayoutManager(
            mobileLayout: (_) => AuthSecondaryMobileLayout(content: content),
            tabletLayout: (_) => AuthSecondaryTabletLayout(content: content),
            desktopLayout: (_) => AuthSecondaryDesktopLayout(
              heroPanel: AuthDesktopHeroPanel(
                title: l10n.completeProfileTitle,
                subtitle: l10n.completeProfileSubtitle,
              ),
              content: GlassContainer(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: content,
              ),
            ),
          );
        },
      ),
    );
  }
}
