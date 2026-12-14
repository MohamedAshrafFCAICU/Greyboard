import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_auth_repository.dart';

class ResetPasswordUseCase {
  final IAuthRepository repository;

  const ResetPasswordUseCase(this.repository);

  Future<Either<Failure, String>> call({
    required String code,
    String? email,
    String? usernameOrEmail,
    required String newPassword,
    required String confirmNewPassword,
  }) {
    return repository.resetPassword(
      code: code,
      email: email,
      usernameOrEmail: usernameOrEmail,
      newPassword: newPassword,
      confirmNewPassword: confirmNewPassword,
    );
  }
}
