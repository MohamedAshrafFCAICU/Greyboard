import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/social_auth_provider_type.dart';

enum AuthStatus {
  unknown,
  unauthenticated,
  authenticated,
  needsProfileCompletion,
}

/// Identifies which screen/flow produced feedback so inactive screens never
/// react to or display feedback from another auth route.
enum AuthActionOrigin {
  none,
  login,
  sso,
  register,
  confirmEmail,
  confirmEmailChange,
  forgotPassword,
  resetPassword,
  completeProfile,
  sessionRevoked,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final AuthSession? session;
  final bool isSubmitting;
  final bool isCheckingProfile;
  final SocialAuthProviderType? activeSsoProvider;
  final AuthActionOrigin actionOrigin;
  final String? errorMessage;
  final Map<String, List<String>> fieldErrors;
  final String? successMessage;
  final String? registeredEmail;
  final bool emailConfirmed;
  final String? resetEmailSentTo;
  final bool passwordResetSuccess;
  final bool needsEmailVerification;
  final DateTime? actionTimestamp;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.session,
    this.isSubmitting = false,
    this.isCheckingProfile = false,
    this.activeSsoProvider,
    this.actionOrigin = AuthActionOrigin.none,
    this.errorMessage,
    this.fieldErrors = const {},
    this.successMessage,
    this.registeredEmail,
    this.emailConfirmed = false,
    this.resetEmailSentTo,
    this.passwordResetSuccess = false,
    this.needsEmailVerification = false,
    this.actionTimestamp,
  });

  bool get isAuthenticated =>
      status == AuthStatus.authenticated ||
      status == AuthStatus.needsProfileCompletion;

  bool get isAdmin => session?.isAdmin ?? false;

  String? firstFieldError(String field) {
    final target = field.trim().toLowerCase();
    for (final entry in fieldErrors.entries) {
      if (entry.key.toLowerCase() == target && entry.value.isNotEmpty) {
        return entry.value.first;
      }
    }
    return null;
  }

  AuthState copyWith({
    AuthStatus? status,
    FieldUpdate<AuthSession?>? session,
    bool? isSubmitting,
    bool? isCheckingProfile,
    FieldUpdate<SocialAuthProviderType?>? activeSsoProvider,
    AuthActionOrigin? actionOrigin,
    FieldUpdate<String?>? errorMessage,
    Map<String, List<String>>? fieldErrors,
    FieldUpdate<String?>? successMessage,
    FieldUpdate<String?>? registeredEmail,
    bool? emailConfirmed,
    FieldUpdate<String?>? resetEmailSentTo,
    bool? passwordResetSuccess,
    bool? needsEmailVerification,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: session != null ? session.value : this.session,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isCheckingProfile: isCheckingProfile ?? this.isCheckingProfile,
      activeSsoProvider: activeSsoProvider != null
          ? activeSsoProvider.value
          : this.activeSsoProvider,
      actionOrigin: actionOrigin ?? this.actionOrigin,
      errorMessage: errorMessage != null
          ? errorMessage.value
          : this.errorMessage,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      successMessage: successMessage != null
          ? successMessage.value
          : this.successMessage,
      registeredEmail: registeredEmail != null
          ? registeredEmail.value
          : this.registeredEmail,
      emailConfirmed: emailConfirmed ?? this.emailConfirmed,
      resetEmailSentTo: resetEmailSentTo != null
          ? resetEmailSentTo.value
          : this.resetEmailSentTo,
      passwordResetSuccess: passwordResetSuccess ?? this.passwordResetSuccess,
      needsEmailVerification:
          needsEmailVerification ?? this.needsEmailVerification,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  AuthState clearedFeedback({
    AuthActionOrigin? origin,
    bool resetScreenFlags = false,
  }) {
    return copyWith(
      actionOrigin: origin ?? AuthActionOrigin.none,
      errorMessage: const FieldUpdate(null),
      fieldErrors: const {},
      successMessage: const FieldUpdate(null),
      needsEmailVerification: false,
      actionTimestamp: const FieldUpdate(null),
      registeredEmail: resetScreenFlags ? const FieldUpdate(null) : null,
      emailConfirmed: resetScreenFlags ? false : null,
      resetEmailSentTo: resetScreenFlags ? const FieldUpdate(null) : null,
      passwordResetSuccess: resetScreenFlags ? false : null,
    );
  }

  @override
  List<Object?> get props => [
    status,
    session,
    isSubmitting,
    isCheckingProfile,
    activeSsoProvider,
    actionOrigin,
    errorMessage,
    fieldErrors,
    successMessage,
    registeredEmail,
    emailConfirmed,
    resetEmailSentTo,
    passwordResetSuccess,
    needsEmailVerification,
    actionTimestamp,
  ];
}
