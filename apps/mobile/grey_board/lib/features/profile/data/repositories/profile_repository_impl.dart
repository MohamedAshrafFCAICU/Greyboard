import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/auth/i_token_storage.dart';
import '../../../../core/auth/profile_session_sync_bus.dart';
import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/optional/multipart_upload_helper.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/media_file_validator.dart';
import '../../domain/entities/avatar_upload_input.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/i_profile_repository.dart';
import '../datasources/profile_local_data_source.dart';
import '../datasources/profile_remote_data_source.dart';
import '../models/user_profile_model.dart';

/// Tier-2 SWR repository for User Profile implementing:
/// - 0ms synchronous cache reads ([SyncCachedRepository<UserProfile>])
/// - Rule 10 session-scoped fetch-once hydration + synchronous `_inFlightGet` dedup
/// - Cross-user abort guard discarding stale responses on session switch/logout
/// - Decoupled domain identity sync via [ProfileSessionSyncBus] & [ITokenStorage]
class ProfileRepositoryImpl
    implements IProfileRepository, SyncCachedRepository<UserProfile> {
  static const String _scopeKey = 'profile';

  final IProfileLocalDataSource localDataSource;
  final IProfileRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final ITokenStorage tokenStorage;
  final ProfileSessionSyncBus profileSessionSyncBus;

  final Set<String> _hydratedScopes = <String>{};
  final StreamController<UserProfile> _profileUpdatesController =
      StreamController<UserProfile>.broadcast();

  Future<Either<Failure, UserProfile>>? _inFlightGet;

  ProfileRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.storageService,
    required this.tokenStorage,
    required this.profileSessionSyncBus,
  });

  @override
  Stream<UserProfile> get profileUpdates => _profileUpdatesController.stream;

  @override
  SyncCacheSnapshot<UserProfile>? getCachedSync() =>
      localDataSource.getCachedSync();

  @override
  void resetHydration() {
    _hydratedScopes.clear();
    _inFlightGet = null;
  }

  String _activeScopeKey(String userId) => '$userId::$_scopeKey';

  @override
  Future<Either<Failure, UserProfile?>> getCachedProfile() async {
    try {
      final cached = localDataSource.getCachedProfile();
      return Right(cached?.toEntity());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> getProfile({bool forceRefresh = false}) {
    final capturedUserId = storageService.activeUserId;
    final scope = _activeScopeKey(capturedUserId);

    if (!forceRefresh &&
        capturedUserId.isNotEmpty &&
        _hydratedScopes.contains(scope)) {
      final cached = localDataSource.getCachedProfile();
      if (cached != null) {
        return Future.value(Right(cached.toEntity()));
      }
    }

    if (!forceRefresh && _inFlightGet != null) {
      return _inFlightGet!;
    }

    // Synchronous assignment before any await prevents duplicate concurrent HTTP calls.
    final future = _fetchAndCacheProfile(capturedUserId: capturedUserId);
    _inFlightGet = future;
    return future;
  }

  Future<Either<Failure, UserProfile>> _fetchAndCacheProfile({
    required String capturedUserId,
  }) async {
    try {
      final model = await remoteDataSource.getProfile();
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }

      await _persistAndBroadcast(model, capturedUserId: capturedUserId);
      _hydratedScopes.add(_activeScopeKey(capturedUserId));
      return Right(model.toEntity());
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    } finally {
      _inFlightGet = null;
    }
  }

  @override
  Future<Either<Failure, UserProfile>> updateProfile(
    UpdateProfileParams params,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.updateProfile(params);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      await _persistAndBroadcast(model, capturedUserId: capturedUserId);
      _hydratedScopes.add(_activeScopeKey(capturedUserId));
      return Right(model.toEntity());
    } on ServerException catch (e) {
      return Left(_mapServerException(e, conflictField: 'phoneNumber'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> uploadProfilePicture(
    AvatarUploadInput input,
  ) async {
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.uploadProfilePicture(input);
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      await _persistAndBroadcast(model, capturedUserId: capturedUserId);
      _hydratedScopes.add(_activeScopeKey(capturedUserId));
      return Right(model.toEntity());
    } on MediaValidationFailure catch (e) {
      return Left(_mapMediaFailure(e));
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserProfile>> deleteProfilePicture() async {
    final capturedUserId = storageService.activeUserId;
    try {
      final model = await remoteDataSource.deleteProfilePicture();
      if (storageService.activeUserId != capturedUserId ||
          capturedUserId.isEmpty) {
        return const Left(CacheFailure('Session changed mid-flight.'));
      }
      await _persistAndBroadcast(model, capturedUserId: capturedUserId);
      _hydratedScopes.add(_activeScopeKey(capturedUserId));
      return Right(model.toEntity());
    } on ServerException catch (e) {
      return Left(_mapServerException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> changeEmail(String newEmail) async {
    try {
      final message = await remoteDataSource.changeEmail(newEmail);
      return Right(message);
    } on ServerException catch (e) {
      return Left(_mapChangeEmailException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> changePassword(
    ChangePasswordParams params,
  ) async {
    try {
      final message = await remoteDataSource.changePassword(params);
      return Right(message);
    } on ServerException catch (e) {
      return Left(_mapChangePasswordException(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Future<void> _persistAndBroadcast(
    UserProfileModel model, {
    required String capturedUserId,
  }) async {
    await localDataSource.saveProfile(model);
    final entity = model.toEntity();

    await tokenStorage.updateUserSummary(
      fullName: entity.fullName,
      email: entity.email,
    );

    profileSessionSyncBus.publishIdentity(
      ProfileIdentitySyncEvent(
        userId: entity.userId.isNotEmpty ? entity.userId : capturedUserId,
        fullName: entity.fullName,
        email: entity.email,
        pictureUrl: entity.pictureUrl,
      ),
    );

    if (!_profileUpdatesController.isClosed) {
      _profileUpdatesController.add(entity);
    }
  }

  MediaInputFailure _mapMediaFailure(MediaValidationFailure failure) {
    final mapped = switch (failure.code) {
      MediaValidationErrorCode.unreadable => MediaInputErrorCode.unreadable,
      MediaValidationErrorCode.emptyFile => MediaInputErrorCode.emptyFile,
      MediaValidationErrorCode.disallowedExtension =>
        MediaInputErrorCode.disallowedExtension,
      MediaValidationErrorCode.suspiciousFileName =>
        MediaInputErrorCode.suspiciousFileName,
      MediaValidationErrorCode.fileTooLarge => MediaInputErrorCode.fileTooLarge,
      MediaValidationErrorCode.invalidSignature =>
        MediaInputErrorCode.invalidSignature,
    };
    return MediaInputFailure(mapped, failure.message);
  }

  Failure _mapChangeEmailException(ServerException e) {
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    final msgLower = e.message.toLowerCase();
    if (e.statusCode == 409 ||
        (e.statusCode == 400 && msgLower.contains('same as your current'))) {
      return ValidationFailure(
        e.message,
        fieldErrors: <String, List<String>>{
          'newEmail': <String>[e.message],
        },
      );
    }
    return _mapServerException(e);
  }

  Failure _mapChangePasswordException(ServerException e) {
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    final msgLower = e.message.toLowerCase();
    if ((e.statusCode == 400 || e.statusCode == 401) &&
        msgLower.contains('current password') &&
        (msgLower.contains('incorrect') || msgLower.contains('invalid'))) {
      return ValidationFailure(
        e.message,
        fieldErrors: <String, List<String>>{
          'currentPassword': <String>[e.message],
        },
      );
    }
    return _mapServerException(e);
  }

  Failure _mapServerException(ServerException e, {String? conflictField}) {
    if (e.validationErrors != null && e.validationErrors!.isNotEmpty) {
      return ValidationFailure(e.message, fieldErrors: e.validationErrors);
    }
    if (e.statusCode == 409 && conflictField != null) {
      return ValidationFailure(
        e.message,
        fieldErrors: <String, List<String>>{
          conflictField: <String>[e.message],
        },
      );
    }
    if (e.statusCode == 401) {
      return AuthFailure(e.message);
    }
    if (e.statusCode == 404) {
      return NotFoundFailure(e.message);
    }
    return ServerFailure(e.message, e.errorCode, e.statusCode);
  }
}
