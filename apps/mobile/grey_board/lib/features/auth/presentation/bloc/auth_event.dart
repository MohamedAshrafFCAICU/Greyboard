import 'package:equatable/equatable.dart';

import '../../domain/entities/social_auth_provider_type.dart';
import '../../domain/repositories/i_auth_repository.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// 0ms local-only cold-boot check (zero network calls).
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthLoginSubmitted extends AuthEvent {
  final String username;
  final String password;
  final bool rememberMe;

  const AuthLoginSubmitted({
    required this.username,
    required this.password,
    required this.rememberMe,
  });

  @override
  List<Object?> get props => [username, password, rememberMe];
}

class AuthSsoSubmitted extends AuthEvent {
  final SocialAuthProviderType provider;
  final bool rememberMe;

  const AuthSsoSubmitted({required this.provider, required this.rememberMe});

  @override
  List<Object?> get props => [provider, rememberMe];
}

class AuthRegisterSubmitted extends AuthEvent {
  final RegisterParams params;

  const AuthRegisterSubmitted(this.params);

  @override
  List<Object?> get props => [params];
}

class AuthConfirmEmailRequested extends AuthEvent {
  final String code;
  final String? email;
  final String? usernameOrEmail;
  final bool isEmailChange;

  const AuthConfirmEmailRequested({
    required this.code,
    this.email,
    this.usernameOrEmail,
    this.isEmailChange = false,
  });

  @override
  List<Object?> get props => [code, email, usernameOrEmail, isEmailChange];
}

class AuthResendConfirmationRequested extends AuthEvent {
  final String? email;
  final String? usernameOrEmail;

  const AuthResendConfirmationRequested({this.email, this.usernameOrEmail});

  @override
  List<Object?> get props => [email, usernameOrEmail];
}

class AuthForgotPasswordRequested extends AuthEvent {
  final String email;

  const AuthForgotPasswordRequested({required this.email});

  @override
  List<Object?> get props => [email];
}

class AuthResendResetCodeRequested extends AuthEvent {
  final String email;

  const AuthResendResetCodeRequested({required this.email});

  @override
  List<Object?> get props => [email];
}

class AuthResetPasswordRequested extends AuthEvent {
  final String code;
  final String? email;
  final String? usernameOrEmail;
  final String newPassword;
  final String confirmNewPassword;

  const AuthResetPasswordRequested({
    required this.code,
    this.email,
    this.usernameOrEmail,
    required this.newPassword,
    required this.confirmNewPassword,
  });

  @override
  List<Object?> get props => [
    code,
    email,
    usernameOrEmail,
    newPassword,
    confirmNewPassword,
  ];
}

/// Triggered strictly on `CompleteProfileScreen` mount to skip if DOB exists.
class AuthCompleteProfileCheckRequested extends AuthEvent {
  const AuthCompleteProfileCheckRequested();
}

class AuthCompleteProfileSubmitted extends AuthEvent {
  final CompleteProfileParams params;

  const AuthCompleteProfileSubmitted(this.params);

  @override
  List<Object?> get props => [params];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthUnauthorizedReceived extends AuthEvent {
  final String? reasonCode;

  const AuthUnauthorizedReceived({this.reasonCode});

  @override
  List<Object?> get props => [reasonCode];
}

class AuthFeedbackCleared extends AuthEvent {
  const AuthFeedbackCleared();
}

class AuthSessionProfileSynced extends AuthEvent {
  final String userId;
  final String fullName;
  final String email;
  final String? pictureUrl;

  const AuthSessionProfileSynced({
    required this.userId,
    required this.fullName,
    required this.email,
    this.pictureUrl,
  });

  @override
  List<Object?> get props => [userId, fullName, email, pictureUrl];
}
