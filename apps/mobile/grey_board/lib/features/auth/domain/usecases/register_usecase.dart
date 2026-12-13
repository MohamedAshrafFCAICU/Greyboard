import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_auth_repository.dart';

class RegisterUseCase {
  final IAuthRepository repository;

  const RegisterUseCase(this.repository);

  Future<Either<Failure, RegistrationResult>> call(RegisterParams params) {
    return repository.register(params);
  }
}
