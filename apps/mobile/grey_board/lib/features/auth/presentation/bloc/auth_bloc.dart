import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/profile_session_sync_bus.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/auth_event_bus.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/usecases/complete_profile_usecase.dart';
import '../../domain/usecases/confirm_email_usecase.dart';
import '../../domain/usecases/external_login_usecase.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/resend_confirmation_email_usecase.dart';
import '../../domain/usecases/reset_password_usecase.dart';
import '../../domain/usecases/restore_local_session_usecase.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final RestoreLocalSessionUseCase restoreLocalSessionUseCase;
  final LoginUseCase loginUseCase;
  final ExternalLoginUseCase externalLoginUseCase;
  final RegisterUseCase registerUseCase;
  final ConfirmEmailUseCase confirmEmailUseCase;
  final ResendConfirmationEmailUseCase resendConfirmationEmailUseCase;
  final ForgotPasswordUseCase forgotPasswordUseCase;
  final ResetPasswordUseCase resetPasswordUseCase;
  final GetProfileUseCase getProfileUseCase;
  final CompleteProfileUseCase completeProfileUseCase;
  final LogoutUseCase logoutUseCase;
  final AuthEventBus authEventBus;
  final ProfileSessionSyncBus? profileSessionSyncBus;

  StreamSubscription<UnauthorizedReason>? _unauthorizedSub;
  StreamSubscription<ProfileIdentitySyncEvent>? _profileSyncSub;
  bool _isWipingSession = false;

  AuthBloc({
    required this.restoreLocalSessionUseCase,
    required this.loginUseCase,
    required this.externalLoginUseCase,
    required this.registerUseCase,
    required this.confirmEmailUseCase,
    required this.resendConfirmationEmailUseCase,
    required this.forgotPasswordUseCase,
    required this.resetPasswordUseCase,
    required this.getProfileUseCase,
    required this.completeProfileUseCase,
    required this.logoutUseCase,
    required this.authEventBus,
    this.profileSessionSyncBus,
  }) : super(const AuthState()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthSsoSubmitted>(_onSsoSubmitted);
    on<AuthRegisterSubmitted>(_onRegisterSubmitted);
    on<AuthConfirmEmailRequested>(_onConfirmEmailRequested);
    on<AuthResendConfirmationRequested>(_onResendConfirmationRequested);
    on<AuthForgotPasswordRequested>(_onForgotPasswordRequested);
    on<AuthResendResetCodeRequested>(_onResendResetCodeRequested);
    on<AuthResetPasswordRequested>(_onResetPasswordRequested);
    on<AuthCompleteProfileCheckRequested>(_onCompleteProfileCheckRequested);
    on<AuthCompleteProfileSubmitted>(_onCompleteProfileSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthUnauthorizedReceived>(_onUnauthorizedReceived);
    on<AuthFeedbackCleared>(_onFeedbackCleared);
    on<AuthSessionProfileSynced>(_onSessionProfileSynced);

    _unauthorizedSub = authEventBus.onUnauthorized.listen((reason) {
      add(AuthUnauthorizedReceived(reasonCode: reason.name));
    });
    _profileSyncSub = profileSessionSyncBus?.stream.listen((syncEvent) {
      add(
        AuthSessionProfileSynced(
          userId: syncEvent.userId,
          fullName: syncEvent.fullName,
          email: syncEvent.email,
          pictureUrl: syncEvent.pictureUrl,
        ),
      );
    });
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    final result = await restoreLocalSessionUseCase();
    result.fold(
      (_) => emit(
        state.clearedFeedback().copyWith(
          status: AuthStatus.unauthenticated,
          session: const FieldUpdate(null),
        ),
      ),
      (session) {
        if (session == null) {
          emit(
            state.clearedFeedback().copyWith(
              status: AuthStatus.unauthenticated,
              session: const FieldUpdate(null),
            ),
          );
        } else {
          final nextStatus = (session.isNewUser && !session.isAdmin)
              ? AuthStatus.needsProfileCompletion
              : AuthStatus.authenticated;
          emit(
            state.clearedFeedback().copyWith(
              status: nextStatus,
              session: FieldUpdate<AuthSession?>(session),
            ),
          );
        }
      },
    );
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state
          .clearedFeedback(origin: AuthActionOrigin.login)
          .copyWith(
            isSubmitting: true,
            activeSsoProvider: const FieldUpdate(null),
          ),
    );

    final result = await loginUseCase(
      username: event.username,
      password: event.password,
      rememberMe: event.rememberMe,
    );

    result.fold(
      (failure) => _emitFailure(emit, failure, AuthActionOrigin.login),
      (session) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          session: FieldUpdate<AuthSession?>(session),
          isSubmitting: false,
          actionOrigin: AuthActionOrigin.login,
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onSsoSubmitted(
    AuthSsoSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state
          .clearedFeedback(origin: AuthActionOrigin.sso)
          .copyWith(
            isSubmitting: true,
            activeSsoProvider: FieldUpdate(event.provider),
          ),
    );

    final result = await externalLoginUseCase(
      provider: event.provider,
      rememberMe: event.rememberMe,
    );

    result.fold(
      (failure) {
        if (failure is AuthCancelledFailure) {
          emit(
            state.clearedFeedback().copyWith(
              isSubmitting: false,
              activeSsoProvider: const FieldUpdate(null),
            ),
          );
          return;
        }
        _emitFailure(emit, failure, AuthActionOrigin.sso);
      },
      (session) {
        final nextStatus = (session.isNewUser && !session.isAdmin)
            ? AuthStatus.needsProfileCompletion
            : AuthStatus.authenticated;
        emit(
          state.copyWith(
            status: nextStatus,
            session: FieldUpdate<AuthSession?>(session),
            isSubmitting: false,
            activeSsoProvider: const FieldUpdate(null),
            actionOrigin: AuthActionOrigin.sso,
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onRegisterSubmitted(
    AuthRegisterSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state
          .clearedFeedback(
            origin: AuthActionOrigin.register,
            resetScreenFlags: true,
          )
          .copyWith(isSubmitting: true),
    );

    final result = await registerUseCase(event.params);

    result.fold(
      (failure) => _emitFailure(emit, failure, AuthActionOrigin.register),
      (reg) => emit(
        state.copyWith(
          isSubmitting: false,
          actionOrigin: AuthActionOrigin.register,
          registeredEmail: FieldUpdate<String?>(reg.email),
          successMessage: FieldUpdate<String?>(reg.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onConfirmEmailRequested(
    AuthConfirmEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    final origin = event.isEmailChange
        ? AuthActionOrigin.confirmEmailChange
        : AuthActionOrigin.confirmEmail;

    emit(
      state
          .clearedFeedback(origin: origin, resetScreenFlags: true)
          .copyWith(isSubmitting: true),
    );

    final result = await confirmEmailUseCase(
      code: event.code,
      email: event.email,
      usernameOrEmail: event.usernameOrEmail,
      isEmailChange: event.isEmailChange,
    );

    result.fold((failure) => _emitFailure(emit, failure, origin), (msg) {
      if (event.isEmailChange && state.isAuthenticated) {
        profileSessionSyncBus?.requestProfileRefresh();
      }
      emit(
        state.copyWith(
          isSubmitting: false,
          actionOrigin: origin,
          emailConfirmed: true,
          otpAttemptsLockedOut: false,
          successMessage: FieldUpdate<String?>(msg),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      );
    });
  }

  Future<void> _onResendConfirmationRequested(
    AuthResendConfirmationRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        isResendingCode: true,
        actionOrigin: AuthActionOrigin.resendConfirmation,
        errorMessage: const FieldUpdate(null),
        fieldErrors: const {},
        successMessage: const FieldUpdate(null),
        resendCooldownSeconds: const FieldUpdate(null),
      ),
    );

    final result = await resendConfirmationEmailUseCase(
      email: event.email,
      usernameOrEmail: event.usernameOrEmail,
    );

    result.fold(
      (failure) {
        final cooldown = failure is RateLimitFailure
            ? failure.retryAfterSeconds
            : null;
        emit(
          state.copyWith(
            isResendingCode: false,
            actionOrigin: AuthActionOrigin.resendConfirmation,
            errorMessage: FieldUpdate<String?>(failure.message),
            fieldErrors: failure is ValidationFailure
                ? (failure.fieldErrors ?? const <String, List<String>>{})
                : const <String, List<String>>{},
            resendCooldownSeconds: FieldUpdate<int?>(cooldown),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (res) => emit(
        state.copyWith(
          isResendingCode: false,
          actionOrigin: AuthActionOrigin.resendConfirmation,
          otpAttemptsLockedOut: false,
          resendCooldownSeconds: FieldUpdate<int?>(res.cooldownSeconds),
          successMessage: FieldUpdate<String?>(res.message),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onForgotPasswordRequested(
    AuthForgotPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state
          .clearedFeedback(
            origin: AuthActionOrigin.forgotPassword,
            resetScreenFlags: true,
          )
          .copyWith(isSubmitting: true),
    );

    final result = await forgotPasswordUseCase(email: event.email);

    result.fold(
      (failure) => _emitFailure(emit, failure, AuthActionOrigin.forgotPassword),
      (msg) => emit(
        state.copyWith(
          isSubmitting: false,
          actionOrigin: AuthActionOrigin.forgotPassword,
          resetEmailSentTo: FieldUpdate<String?>(event.email.trim()),
          successMessage: FieldUpdate<String?>(msg),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onResendResetCodeRequested(
    AuthResendResetCodeRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        isResendingCode: true,
        actionOrigin: AuthActionOrigin.resendResetCode,
        errorMessage: const FieldUpdate(null),
        fieldErrors: const {},
        successMessage: const FieldUpdate(null),
        resendCooldownSeconds: const FieldUpdate(null),
      ),
    );

    final result = await forgotPasswordUseCase(email: event.email);

    result.fold(
      (failure) {
        final cooldown = failure is RateLimitFailure
            ? failure.retryAfterSeconds
            : null;
        emit(
          state.copyWith(
            isResendingCode: false,
            actionOrigin: AuthActionOrigin.resendResetCode,
            errorMessage: FieldUpdate<String?>(failure.message),
            fieldErrors: failure is ValidationFailure
                ? (failure.fieldErrors ?? const <String, List<String>>{})
                : const <String, List<String>>{},
            resendCooldownSeconds: FieldUpdate<int?>(cooldown),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (msg) => emit(
        state.copyWith(
          isResendingCode: false,
          actionOrigin: AuthActionOrigin.resendResetCode,
          otpAttemptsLockedOut: false,
          resendCooldownSeconds: const FieldUpdate<int?>(60),
          successMessage: FieldUpdate<String?>(msg),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onResetPasswordRequested(
    AuthResetPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state
          .clearedFeedback(
            origin: AuthActionOrigin.resetPassword,
            resetScreenFlags: true,
          )
          .copyWith(isSubmitting: true),
    );

    final result = await resetPasswordUseCase(
      code: event.code,
      email: event.email,
      usernameOrEmail: event.usernameOrEmail,
      newPassword: event.newPassword,
      confirmNewPassword: event.confirmNewPassword,
    );

    result.fold(
      (failure) => _emitFailure(emit, failure, AuthActionOrigin.resetPassword),
      (msg) => emit(
        state.copyWith(
          isSubmitting: false,
          actionOrigin: AuthActionOrigin.resetPassword,
          passwordResetSuccess: true,
          otpAttemptsLockedOut: false,
          successMessage: FieldUpdate<String?>(msg),
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onCompleteProfileCheckRequested(
    AuthCompleteProfileCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state.status != AuthStatus.needsProfileCompletion) return;
    emit(
      state
          .clearedFeedback(origin: AuthActionOrigin.completeProfile)
          .copyWith(isCheckingProfile: true),
    );

    final result = await getProfileUseCase();
    await result.fold<Future<void>>(
      (_) async {
        emit(state.copyWith(isCheckingProfile: false));
      },
      (profile) async {
        if (profile.dateOfBirth != null) {
          await completeProfileUseCase.markCompleted();
          emit(
            state.copyWith(
              status: AuthStatus.authenticated,
              session: FieldUpdate<AuthSession?>(
                state.session?.copyWith(isNewUser: false),
              ),
              isCheckingProfile: false,
            ),
          );
        } else {
          emit(state.copyWith(isCheckingProfile: false));
        }
      },
    );
  }

  Future<void> _onCompleteProfileSubmitted(
    AuthCompleteProfileSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state
          .clearedFeedback(origin: AuthActionOrigin.completeProfile)
          .copyWith(isSubmitting: true),
    );

    final result = await completeProfileUseCase(event.params);

    result.fold(
      (failure) =>
          _emitFailure(emit, failure, AuthActionOrigin.completeProfile),
      (session) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          session: FieldUpdate<AuthSession?>(session),
          isSubmitting: false,
          actionOrigin: AuthActionOrigin.completeProfile,
          actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
        ),
      ),
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_isWipingSession) return;
    _isWipingSession = true;
    try {
      emit(state.clearedFeedback().copyWith(isSubmitting: true));
      await logoutUseCase();
      emit(
        state
            .clearedFeedback(resetScreenFlags: true)
            .copyWith(
              status: AuthStatus.unauthenticated,
              session: const FieldUpdate(null),
              isSubmitting: false,
              isCheckingProfile: false,
              activeSsoProvider: const FieldUpdate(null),
            ),
      );
    } finally {
      _isWipingSession = false;
    }
  }

  Future<void> _onUnauthorizedReceived(
    AuthUnauthorizedReceived event,
    Emitter<AuthState> emit,
  ) async {
    if (_isWipingSession || state.status == AuthStatus.unauthenticated) {
      return;
    }
    _isWipingSession = true;
    try {
      await logoutUseCase.wipeOnUnauthorized();
      emit(
        state
            .clearedFeedback(
              origin: AuthActionOrigin.sessionRevoked,
              resetScreenFlags: true,
            )
            .copyWith(
              status: AuthStatus.unauthenticated,
              session: const FieldUpdate(null),
              isSubmitting: false,
              isCheckingProfile: false,
              activeSsoProvider: const FieldUpdate(null),
              actionOrigin: AuthActionOrigin.sessionRevoked,
              errorMessage: FieldUpdate<String?>(event.reasonCode),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
      );
    } finally {
      _isWipingSession = false;
    }
  }

  void _onFeedbackCleared(AuthFeedbackCleared event, Emitter<AuthState> emit) {
    emit(state.clearedFeedback(resetScreenFlags: true));
  }

  void _onSessionProfileSynced(
    AuthSessionProfileSynced event,
    Emitter<AuthState> emit,
  ) {
    final current = state.session;
    if (current == null || current.userId != event.userId) return;
    final nextFullName = event.fullName.trim().isNotEmpty
        ? event.fullName.trim()
        : current.userFullName;
    final nextEmail = event.email.trim().isNotEmpty
        ? event.email.trim()
        : current.email;
    final updated = current.copyWith(
      userFullName: nextFullName,
      email: nextEmail,
      pictureUrl: FieldUpdate<String?>(event.pictureUrl),
    );
    if (updated == current) return;
    emit(state.copyWith(session: FieldUpdate<AuthSession?>(updated)));
  }

  void _emitFailure(
    Emitter<AuthState> emit,
    Failure failure,
    AuthActionOrigin origin,
  ) {
    final fieldErrors = failure is ValidationFailure
        ? (failure.fieldErrors ?? const <String, List<String>>{})
        : const <String, List<String>>{};
    final needsVerification =
        origin == AuthActionOrigin.login && failure is EmailNotConfirmedFailure;
    final isLockedOut = failure is OtpAttemptsExceededFailure;
    final retryAfter = failure is RateLimitFailure
        ? failure.retryAfterSeconds
        : null;

    emit(
      state.copyWith(
        isSubmitting: false,
        isResendingCode: false,
        activeSsoProvider: const FieldUpdate(null),
        actionOrigin: origin,
        errorMessage: FieldUpdate<String?>(failure.message),
        fieldErrors: fieldErrors,
        needsEmailVerification: needsVerification,
        otpAttemptsLockedOut: isLockedOut,
        resendCooldownSeconds: FieldUpdate<int?>(retryAfter),
        actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _unauthorizedSub?.cancel();
    await _profileSyncSub?.cancel();
    return super.close();
  }
}
