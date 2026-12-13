import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/user_profile.dart';
import '../repositories/i_profile_repository.dart';

class GetUserProfileUseCase {
  final IProfileRepository repository;

  const GetUserProfileUseCase(this.repository);

  Future<Either<Failure, UserProfile>> call({bool forceRefresh = false}) {
    return repository.getProfile(forceRefresh: forceRefresh);
  }
}
