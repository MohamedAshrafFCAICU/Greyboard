import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/auth_session.dart';
import '../repositories/i_auth_repository.dart';

class CompleteProfileUseCase {
  final IAuthRepository repository;

  const CompleteProfileUseCase(this.repository);

  Future<Either<Failure, AuthSession>> call(CompleteProfileParams params) {
    return repository.completeProfile(params);
  }

  Future<Either<Failure, void>> markCompleted() {
    return repository.markProfileCompleted();
  }
}
