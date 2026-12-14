import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/resend_confirmation_result.dart';
import '../repositories/i_auth_repository.dart';

class ResendConfirmationEmailUseCase {
  final IAuthRepository repository;

  const ResendConfirmationEmailUseCase(this.repository);

  Future<Either<Failure, ResendConfirmationResult>> call({
    String? email,
    String? usernameOrEmail,
  }) {
    return repository.resendConfirmationEmail(
      email: email,
      usernameOrEmail: usernameOrEmail,
    );
  }
}
