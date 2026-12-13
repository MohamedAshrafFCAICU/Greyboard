import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/user_profile_summary.dart';
import '../repositories/i_auth_repository.dart';

class GetProfileUseCase {
  final IAuthRepository repository;

  const GetProfileUseCase(this.repository);

  Future<Either<Failure, UserProfileSummary>> call() => repository.getProfile();
}
