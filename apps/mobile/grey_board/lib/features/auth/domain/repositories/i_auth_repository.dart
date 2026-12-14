import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/auth_session.dart';
import '../entities/resend_confirmation_result.dart';
import '../entities/social_auth_provider_type.dart';
import '../entities/user_profile_summary.dart';

/// Registration payload submitted to `POST /api/auth/register`.
class RegisterParams {
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String password;
  final String confirmPassword;
  final String? title;
  final String? phoneNumber;
  final DateTime dateOfBirth;
  final String country;

  const RegisterParams({
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    required this.password,
    required this.confirmPassword,
    this.title,
    this.phoneNumber,
    required this.dateOfBirth,
    required this.country,
  });
}

/// Result returned by `POST /api/auth/register`.
class RegistrationResult {
  final String userId;
  final String email;
  final String username;
  final String fullName;
  final String message;

  const RegistrationResult({
    required this.userId,
    required this.email,
    required this.username,
    required this.fullName,
    required this.message,
  });
}

/// Complete-profile payload submitted to `POST /api/user/complete-profile`.
class CompleteProfileParams {
  final String username;
  final String password;
  final String confirmPassword;
  final DateTime dateOfBirth;
  final String country;

  const CompleteProfileParams({
    required this.username,
    required this.password,
    required this.confirmPassword,
    required this.dateOfBirth,
    required this.country,
  });
}

/// Domain repository contract for Greyboard authentication & session lifecycle.
abstract class IAuthRepository {
  /// Purely local 0ms cold-boot restoration (zero network calls).
  Future<Either<Failure, AuthSession?>> restoreLocalSession();

  Future<Either<Failure, AuthSession>> login({
    required String username,
    required String password,
    required bool rememberMe,
  });

  Future<Either<Failure, AuthSession>> externalLogin({
    required SocialAuthProviderType provider,
    required bool rememberMe,
  });

  Future<Either<Failure, RegistrationResult>> register(RegisterParams params);

  Future<Either<Failure, String>> confirmEmail({
    required String code,
    String? email,
    String? usernameOrEmail,
  });

  Future<Either<Failure, ResendConfirmationResult>> resendConfirmationEmail({
    String? email,
    String? usernameOrEmail,
  });

  Future<Either<Failure, String>> confirmEmailChange({required String code});

  Future<Either<Failure, String>> forgotPassword({required String email});

  Future<Either<Failure, String>> resetPassword({
    required String code,
    String? email,
    String? usernameOrEmail,
    required String newPassword,
    required String confirmNewPassword,
  });

  Future<Either<Failure, UserProfileSummary>> getProfile();

  Future<Either<Failure, AuthSession>> completeProfile(
    CompleteProfileParams params,
  );

  Future<Either<Failure, void>> markProfileCompleted();

  Future<Either<Failure, void>> logout();

  Future<Either<Failure, void>> handleUnauthorizedWipe();
}
