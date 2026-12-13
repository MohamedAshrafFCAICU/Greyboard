import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_auth_repository.dart';

class ForgotPasswordUseCase {
  final IAuthRepository repository;

  const ForgotPasswordUseCase(this.repository);

  Future<Either<Failure, String>> call({required String email}) {
    return repository.forgotPassword(email: email);
  }
}
