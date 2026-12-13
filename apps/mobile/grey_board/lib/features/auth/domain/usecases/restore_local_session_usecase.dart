import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/auth_session.dart';
import '../repositories/i_auth_repository.dart';

class RestoreLocalSessionUseCase {
  final IAuthRepository repository;

  const RestoreLocalSessionUseCase(this.repository);

  Future<Either<Failure, AuthSession?>> call() =>
      repository.restoreLocalSession();
}
