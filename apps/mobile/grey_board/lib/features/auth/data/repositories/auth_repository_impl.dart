import 'dart:ui' show Locale;

import 'package:dartz/dartz.dart';

import '../../../../core/auth/i_token_storage.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/network/auth_event_bus.dart';
import '../../../../core/services/session_manager.dart';
import '../../../../core/utils/jwt_claims_decoder.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/resend_confirmation_result.dart';
import '../../domain/entities/social_auth_provider_type.dart';
import '../../domain/entities/user_profile_summary.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../../domain/repositories/i_social_auth_provider.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/auth_tokens_model.dart';

class AuthRepositoryImpl implements IAuthRepository {
  final IAuthRemoteDataSource remoteDataSource;
  final ISocialAuthProvider socialAuthProvider;
  final ITokenStorage tokenStorage;
  final SessionManager sessionManager;
  final AuthEventBus authEventBus;

  const AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.socialAuthProvider,
    required this.tokenStorage,
    required this.sessionManager,
    required this.authEventBus,
  });

  @override
  Future<Either<Failure, AuthSession?>> restoreLocalSession() async {
    try {
      // 1. Clean up any prior ephemeral (rememberMe == false) Hive data left
      // behind after an OS process kill before reading stored credentials.
      final pendingEphemeralUserId = await tokenStorage
          .getPendingEphemeralUserId();
      if (pendingEphemeralUserId != null &&
          pendingEphemeralUserId.trim().isNotEmpty) {
        await sessionManager.storageService.deleteUserBoxes(
          pendingEphemeralUserId,
        );
        await tokenStorage.clearPendingEphemeralUserId();
      }

      final snapshot = await tokenStorage.readSessionSnapshot();
      if (snapshot == null) {
        return const Right(null);
      }

      final claims = JwtClaimsDecoder.decode(snapshot.accessToken);
      final resolvedUserId = snapshot.userId.isNotEmpty
          ? snapshot.userId
          : (claims?.userId ?? '');
      if (resolvedUserId.isEmpty) {
        await tokenStorage.clearTokens();
        return const Right(null);
      }

      final resolvedRole = snapshot.role.isNotEmpty
          ? snapshot.role
          : (claims?.primaryRole ?? 'User');
      final resolvedFullName = snapshot.userFullName.isNotEmpty
          ? snapshot.userFullName
          : (claims?.fullName ?? '');
      final resolvedEmail = snapshot.email.isNotEmpty
          ? snapshot.email
          : (claims?.email ?? '');

      authEventBus.advanceSessionEpoch();
      await sessionManager.switchUserSession(resolvedUserId);

      return Right(
        AuthSession(
          userId: resolvedUserId,
          userFullName: resolvedFullName,
          email: resolvedEmail,
          role: resolvedRole,
          expiresAt: snapshot.expiresAt ?? claims?.expiresAt,
          isNewUser: snapshot.needsProfileCompletion,
        ),
      );
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, AuthSession>> login({
    required String username,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      final tokens = await remoteDataSource.login(
        username: username,
        password: password,
      );
      final session = await _activateAuthenticatedSession(
        tokens: tokens,
        rememberMe: rememberMe,
        needsProfileCompletion: false,
      );
      return Right(session);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, AuthSession>> externalLogin({
    required SocialAuthProviderType provider,
    required bool rememberMe,
  }) async {
    final tokenResult = await socialAuthProvider.getIdToken(provider);
    if (tokenResult.isLeft()) {
      return Left(tokenResult.swap().getOrElse(() => const AuthFailure()));
    }

    final idToken = tokenResult.getOrElse(() => '');
    try {
      final tokens = await remoteDataSource.externalLogin(
        provider: provider,
        idToken: idToken,
      );
      final isNewNonAdmin =
          tokens.isNewUser && tokens.role.trim().toLowerCase() != 'admin';
      final session = await _activateAuthenticatedSession(
        tokens: tokens,
        rememberMe: rememberMe,
        needsProfileCompletion: isNewNonAdmin,
      );
      return Right(session);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, RegistrationResult>> register(
    RegisterParams params,
  ) async {
    try {
      final result = await remoteDataSource.register(params);
      return Right(result.toEntity());
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> confirmEmail({
    required String code,
    String? email,
    String? usernameOrEmail,
  }) async {
    try {
      final message = await remoteDataSource.confirmEmail(
        code: code,
        email: email,
        usernameOrEmail: usernameOrEmail,
      );
      return Right(message);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ResendConfirmationResult>> resendConfirmationEmail({
    String? email,
    String? usernameOrEmail,
  }) async {
    try {
      final result = await remoteDataSource.resendConfirmationEmail(
        email: email,
        usernameOrEmail: usernameOrEmail,
      );
      return Right(result.toEntity());
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> confirmEmailChange({
    required String code,
  }) async {
    try {
      final message = await remoteDataSource.confirmEmailChange(code: code);
      return Right(message);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> forgotPassword({
    required String email,
  }) async {
    try {
      final message = await remoteDataSource.forgotPassword(email: email);
      return Right(message);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> resetPassword({
    required String code,
    String? email,
    String? usernameOrEmail,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    try {
      final message = await remoteDataSource.resetPassword(
        code: code,
        email: email,
        usernameOrEmail: usernameOrEmail,
        newPassword: newPassword,
        confirmNewPassword: confirmNewPassword,
      );
      return Right(message);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserProfileSummary>> getProfile() async {
    try {
      final profile = await remoteDataSource.getProfile();
      return Right(profile.toEntity());
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, AuthSession>> completeProfile(
    CompleteProfileParams params,
  ) async {
    try {
      final tokens = await remoteDataSource.completeProfile(params);
      final remembered = await tokenStorage.isRememberedSession();
      final session = await _activateAuthenticatedSession(
        tokens: tokens,
        rememberMe: remembered,
        needsProfileCompletion: false,
      );
      return Right(session);
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markProfileCompleted() async {
    try {
      await tokenStorage.setNeedsProfileCompletion(false);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      authEventBus.advanceSessionEpoch();
      await socialAuthProvider.signOut();
      await sessionManager.logoutAndWipe();
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> handleUnauthorizedWipe() async {
    try {
      authEventBus.advanceSessionEpoch();
      await socialAuthProvider.signOut();
      await sessionManager.logoutAndWipe();
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<AuthSession> _activateAuthenticatedSession({
    required AuthTokensModel tokens,
    required bool rememberMe,
    required bool needsProfileCompletion,
  }) async {
    final session = tokens.toSession();
    final uid = session.userId.isNotEmpty
        ? session.userId
        : (JwtClaimsDecoder.decode(tokens.accessToken)?.userId ?? '');
    if (uid.isEmpty) {
      throw const ServerException(
        'Authentication response is missing user identifier.',
        statusCode: 500,
      );
    }

    authEventBus.advanceSessionEpoch();
    await tokenStorage.saveSession(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      userId: uid,
      userFullName: session.userFullName,
      email: session.email,
      role: session.role,
      expiresAt: session.expiresAt,
      rememberMe: rememberMe,
      needsProfileCompletion: needsProfileCompletion,
    );
    await sessionManager.switchUserSession(uid);

    return session.copyWith(userId: uid, isNewUser: needsProfileCompletion);
  }

  Failure _mapServerException(ServerException e) {
    if (e is RateLimitException) {
      return RateLimitFailure(
        e.message,
        retryAfterSeconds: e.retryAfterSeconds,
      );
    }
    if (e is OtpAttemptsExceededException) {
      return OtpAttemptsExceededFailure(e.message);
    }
    if (e is EmailNotConfirmedException ||
        e.errorCode == 'EMAIL_NOT_CONFIRMED') {
      return EmailNotConfirmedFailure(_resolveLocalizedUnverifiedMessage());
    }
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 401) {
      return AuthFailure(e.message);
    }
    if (e.statusCode == 404) {
      return NotFoundFailure(e.message);
    }
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }

  String _resolveLocalizedUnverifiedMessage() {
    var lang = 'en';
    try {
      final saved = sessionManager.storageService.getLanguage();
      if (saved.trim().isNotEmpty) {
        lang = saved.trim();
      }
    } catch (_) {}
    final code = lang.toLowerCase().startsWith('ar') ? 'ar' : 'en';
    return lookupAppLocalizations(Locale(code)).emailNotConfirmedToast;
  }
}
