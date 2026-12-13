import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/user_profile.dart';
import '../repositories/i_profile_repository.dart';

class UpdateProfileUseCase {
  final IProfileRepository repository;

  const UpdateProfileUseCase(this.repository);

  Future<Either<Failure, UserProfile>> call(UpdateProfileParams params) {
    return repository.updateProfile(params);
  }
}
