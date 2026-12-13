import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/user_profile.dart';
import '../repositories/i_profile_repository.dart';

class GetCachedProfileUseCase {
  final IProfileRepository repository;

  const GetCachedProfileUseCase(this.repository);

  Future<Either<Failure, UserProfile?>> call() {
    return repository.getCachedProfile();
  }
}
