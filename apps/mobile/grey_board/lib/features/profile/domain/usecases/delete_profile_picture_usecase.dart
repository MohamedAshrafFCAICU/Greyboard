import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/user_profile.dart';
import '../repositories/i_profile_repository.dart';

class DeleteProfilePictureUseCase {
  final IProfileRepository repository;

  const DeleteProfilePictureUseCase(this.repository);

  Future<Either<Failure, UserProfile>> call() {
    return repository.deleteProfilePicture();
  }
}
