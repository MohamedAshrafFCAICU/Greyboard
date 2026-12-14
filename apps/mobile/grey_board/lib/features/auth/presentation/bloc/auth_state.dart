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
  resendConfirmation,
  confirmEmailChange,
  forgotPassword,
  resendResetCode,
  resetPassword,
  completeProfile,
  sessionRevoked,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final AuthSession? session;
  final bool isSubmitting;
  final bool isResendingCode;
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
  final int? resendCooldownSeconds;
  final bool otpAttemptsLockedOut;
  final DateTime? actionTimestamp;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.session,
    this.isSubmitting = false,
    this.isResendingCode = false,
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
    this.resendCooldownSeconds,
    this.otpAttemptsLockedOut = false,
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
    bool? isResendingCode,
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
    FieldUpdate<int?>? resendCooldownSeconds,
    bool? otpAttemptsLockedOut,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: session != null ? session.value : this.session,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isResendingCode: isResendingCode ?? this.isResendingCode,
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
      resendCooldownSeconds: resendCooldownSeconds != null
          ? resendCooldownSeconds.value
          : this.resendCooldownSeconds,
      otpAttemptsLockedOut: otpAttemptsLockedOut ?? this.otpAttemptsLockedOut,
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
      isResendingCode: false,
      actionOrigin: origin ?? AuthActionOrigin.none,
      errorMessage: const FieldUpdate(null),
      fieldErrors: const {},
      successMessage: const FieldUpdate(null),
      needsEmailVerification: false,
      resendCooldownSeconds: const FieldUpdate(null),
      actionTimestamp: const FieldUpdate(null),
      registeredEmail: resetScreenFlags ? const FieldUpdate(null) : null,
      emailConfirmed: resetScreenFlags ? false : null,
      resetEmailSentTo: resetScreenFlags ? const FieldUpdate(null) : null,
      passwordResetSuccess: resetScreenFlags ? false : null,
      otpAttemptsLockedOut: resetScreenFlags ? false : null,
    );
  }

  @override
  List<Object?> get props => [
    status,
    session,
    isSubmitting,
    isResendingCode,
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
    resendCooldownSeconds,
    otpAttemptsLockedOut,
    actionTimestamp,
  ];
}
