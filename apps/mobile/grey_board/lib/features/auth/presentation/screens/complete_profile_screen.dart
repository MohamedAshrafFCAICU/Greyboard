import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/layout_manager/adaptive_layout_manager.dart';
import '../../../../core/shell/auth_app_shell.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/app_loading_status_view.dart';
import '../../../../core/widgets/app_selection_modal.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../utils/auth_constants.dart';
import '../widgets/auth_desktop_hero_panel.dart';
import '../widgets/complete_profile_form.dart';
import '../widgets/components/auth_secondary_desktop_layout.dart';
import '../widgets/components/auth_secondary_mobile_layout.dart';
import '../widgets/components/auth_secondary_tablet_layout.dart';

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

  bool _showPasswordHints = false;
  DateTime? _selectedDob;
  String? _selectedCountry;
  String? _dobError;
  String? _countryError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthCompleteProfileCheckRequested());
    });
  }

  @override
  void dispose() {
    _passwordFocusNode.dispose();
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
    final countryItems = AuthConstants.validCountries
        .map((c) => SelectionItem<String>(value: c, label: c))
        .toList(growable: false);

    return AuthAppShell(
      title: l10n.completeProfileTitle,
      showBackButton: false,
      maxWidth: double.infinity,
      useGlassCard: false,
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

          final Widget content = state.isCheckingProfile
              ? AppLoadingStatusView(
                  message: l10n.checkingProfile,
                  icon: AppIcons.profileFill,
                )
              : CompleteProfileForm(
                  formKey: _formKey,
                  usernameController: _usernameController,
                  passwordController: _passwordController,
                  confirmPasswordController: _confirmPasswordController,
                  passwordFocusNode: _passwordFocusNode,
                  confirmPasswordFocusNode: _confirmPasswordFocusNode,
                  selectedDob: _selectedDob,
                  selectedCountry: _selectedCountry,
                  dobError:
                      _dobError ??
                      (isOrigin ? state.firstFieldError('dateOfBirth') : null),
                  countryError:
                      _countryError ??
                      (isOrigin ? state.firstFieldError('country') : null),
                  usernameServerError: isOrigin
                      ? state.firstFieldError('username')
                      : null,
                  passwordServerError: isOrigin
                      ? state.firstFieldError('password')
                      : null,
                  confirmPasswordServerError: isOrigin
                      ? state.firstFieldError('confirmPassword')
                      : null,
                  showPasswordHints: _showPasswordHints,
                  isSubmitting: state.isSubmitting && isOrigin,
                  countryItems: countryItems,
                  onPickDob: _pickDob,
                  onCountryChanged: (val) => setState(() {
                    _selectedCountry = val;
                    _countryError = null;
                  }),
                  onSubmit: _submit,
                  onUseAnotherAccount: () =>
                      context.read<AuthBloc>().add(const AuthLogoutRequested()),
                );

          return AdaptiveLayoutManager(
            mobileLayout: (_) => AuthSecondaryMobileLayout(content: content),
            tabletLayout: (_) => AuthSecondaryTabletLayout(content: content),
            desktopLayout: (_) => AuthSecondaryDesktopLayout(
              heroPanel: AuthDesktopHeroPanel(
                title: l10n.completeProfileTitle,
                subtitle: l10n.completeProfileSubtitle,
              ),
              content: content,
            ),
          );
        },
      ),
    );
  }
}
