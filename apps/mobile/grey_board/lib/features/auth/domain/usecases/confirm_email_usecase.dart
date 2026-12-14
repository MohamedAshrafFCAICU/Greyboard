import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_auth_repository.dart';

class ConfirmEmailUseCase {
  final IAuthRepository repository;

  const ConfirmEmailUseCase(this.repository);

  Future<Either<Failure, String>> call({
    required String code,
    String? email,
    String? usernameOrEmail,
    bool isEmailChange = false,
  }) {
    if (isEmailChange) {
      return repository.confirmEmailChange(code: code);
    }
    return repository.confirmEmail(
      code: code,
      email: email,
      usernameOrEmail: usernameOrEmail,
    );
  }
}
