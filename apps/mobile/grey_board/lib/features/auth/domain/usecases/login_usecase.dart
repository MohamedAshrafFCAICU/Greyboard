import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/auth_session.dart';
import '../repositories/i_auth_repository.dart';

class LoginUseCase {
  final IAuthRepository repository;

  const LoginUseCase(this.repository);

  Future<Either<Failure, AuthSession>> call({
    required String username,
    required String password,
    required bool rememberMe,
  }) {
    return repository.login(
      username: username,
      password: password,
      rememberMe: rememberMe,
    );
  }
}
