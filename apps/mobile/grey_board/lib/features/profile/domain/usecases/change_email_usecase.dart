import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_profile_repository.dart';

class ChangeEmailUseCase {
  final IProfileRepository repository;

  const ChangeEmailUseCase(this.repository);

  Future<Either<Failure, String>> call(String newEmail) {
    return repository.changeEmail(newEmail);
  }
}
