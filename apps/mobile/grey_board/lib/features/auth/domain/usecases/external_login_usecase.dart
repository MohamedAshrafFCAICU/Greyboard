import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/auth_session.dart';
import '../entities/social_auth_provider_type.dart';
import '../repositories/i_auth_repository.dart';

class ExternalLoginUseCase {
  final IAuthRepository repository;

  const ExternalLoginUseCase(this.repository);

  Future<Either<Failure, AuthSession>> call({
    required SocialAuthProviderType provider,
    required bool rememberMe,
  }) {
    return repository.externalLogin(provider: provider, rememberMe: rememberMe);
  }
}
