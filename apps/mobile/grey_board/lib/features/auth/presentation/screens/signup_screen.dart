import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_inline_link.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../../../core/widgets/app_step_progress_bar.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';
import '../utils/auth_route_args.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/components/signup_desktop_layout.dart';
import '../widgets/components/signup_mobile_layout.dart';
import '../widgets/components/signup_tablet_layout.dart';
import '../widgets/signup_step1_form.dart';
import '../widgets/signup_step2_form.dart';
import '../widgets/signup_success_view.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  /// Returns `true` when [fieldErrors] contains any canonical Step-1 DTO key.
  static bool hasStep1FieldError(Map<String, List<String>> fieldErrors) {
    for (final entry in fieldErrors.entries) {
      if (entry.value.isEmpty) continue;
      final k = entry.key.trim().toLowerCase();
      if (k == 'firstname' ||
          k == 'lastname' ||
          k == 'username' ||
          k == 'email' ||
          k == 'password' ||
          k == 'confirmpassword') {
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
  bool _showPasswordHints = false;
  String _selectedDialCode = '+20';
  DateTime? _selectedDob;
  String? _selectedCountry;
  String? _dobError;
  String? _countryError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthFeedbackCleared());
    });
  }

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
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
        maxWidth: double.infinity,
        useGlassCard: false,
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

            final Widget formContent;
            if (registeredEmail != null && registeredEmail.isNotEmpty) {
              formContent = SignupSuccessView(
                registeredEmail: registeredEmail,
                onEnterCode: () => context.push(
                  '/confirm-email',
                  extra: ConfirmEmailRouteArgs(
                    identifier: registeredEmail,
                    isIdentifierEmail: true,
                    initialCooldownSeconds: 60,
                  ),
                ),
                onBackToLogin: () => context.go('/login'),
              );
            } else {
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

              final step1Form = KeyedSubtree(
                key: const ValueKey('signup_step_1'),
                child: SignupStep1Form(
                  formKey: _step1FormKey,
                  firstNameController: _firstNameController,
                  lastNameController: _lastNameController,
                  usernameController: _usernameController,
                  emailController: _emailController,
                  passwordController: _passwordController,
                  confirmPasswordController: _confirmPasswordController,
                  firstNameFocus: _firstNameFocus,
                  lastNameFocus: _lastNameFocus,
                  usernameFocus: _usernameFocus,
                  emailFocus: _emailFocus,
                  passwordFocusNode: _passwordFocusNode,
                  confirmPasswordFocus: _confirmPasswordFocus,
                  state: state,
                  isOrigin: isOrigin,
                  showPasswordHints: _showPasswordHints,
                  onContinue: _advanceToStep2,
                ),
              );

              final step2Form = KeyedSubtree(
                key: const ValueKey('signup_step_2'),
                child: SignupStep2Form(
                  formKey: _step2FormKey,
                  titleController: _titleController,
                  phoneController: _phoneController,
                  titleFocus: _titleFocus,
                  phoneFocus: _phoneFocus,
                  selectedDialCode: _selectedDialCode,
                  selectedDob: _selectedDob,
                  selectedCountry: _selectedCountry,
                  dobError: _dobError,
                  countryError: _countryError,
                  state: state,
                  isOrigin: isOrigin,
                  dialItems: dialItems,
                  countryItems: countryItems,
                  onDialCodeChanged: (val) =>
                      setState(() => _selectedDialCode = val),
                  onPickDob: _pickDob,
                  onCountryChanged: (val) => setState(() {
                    _selectedCountry = val;
                    _countryError = null;
                  }),
                  onSubmit: _submit,
                  onBackStep: () => _goToStep(0),
                ),
              );

              formContent = AutofillGroup(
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
                    AppStepProgressBar(
                      currentStep: _currentStep,
                      totalSteps: 2,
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
            }

            return AdaptiveLayoutManager(
              mobileLayout: (_) => SignupMobileLayout(formContent: formContent),
              tabletLayout: (_) => SignupTabletLayout(formContent: formContent),
              desktopLayout: (_) => SignupDesktopLayout(
                heroPanel: AuthDesktopHeroPanel(
                  title: l10n.createAccountTitle,
                  subtitle: l10n.createAccountSubtitle,
                ),
                formContent: formContent,
              ),
            );
          },
        ),
      ),
    );
  }
}
