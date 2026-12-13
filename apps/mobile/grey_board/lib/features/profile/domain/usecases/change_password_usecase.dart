import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/i_profile_repository.dart';

class ChangePasswordUseCase {
  final IProfileRepository repository;

  const ChangePasswordUseCase(this.repository);

  Future<Either<Failure, String>> call(ChangePasswordParams params) {
    return repository.changePassword(params);
  }
}
