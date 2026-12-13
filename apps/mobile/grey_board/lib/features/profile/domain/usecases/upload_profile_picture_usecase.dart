import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/avatar_upload_input.dart';
import '../entities/user_profile.dart';
import '../repositories/i_profile_repository.dart';

class UploadProfilePictureUseCase {
  final IProfileRepository repository;

  const UploadProfilePictureUseCase(this.repository);

  Future<Either<Failure, UserProfile>> call(AvatarUploadInput input) {
    return repository.uploadProfilePicture(input);
  }
}
