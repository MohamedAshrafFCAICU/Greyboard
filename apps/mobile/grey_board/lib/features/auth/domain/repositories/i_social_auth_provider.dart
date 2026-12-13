import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/social_auth_provider_type.dart';

/// Domain-level abstraction for Google & Microsoft OIDC authentication.
///
/// Implementations return a raw OIDC **ID Token JWT** (`idToken`) so the
/// Domain and Presentation layers remain decoupled from native SSO SDKs.
abstract class ISocialAuthProvider {
  Future<Either<Failure, String>> getIdToken(SocialAuthProviderType provider);

  Future<void> signOut();
}
