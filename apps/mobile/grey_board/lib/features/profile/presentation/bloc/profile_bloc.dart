import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/auth/profile_session_sync_bus.dart';
import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/field_update.dart';
import '../../../../core/utils/media_url_resolver.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/i_profile_repository.dart';
import '../../domain/usecases/delete_profile_picture_usecase.dart';
import '../../domain/usecases/get_user_profile_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../domain/usecases/upload_profile_picture_usecase.dart';
import 'profile_event.dart';
import 'profile_state.dart';

typedef AvatarImageEvictor = Future<void> Function(String resolvedUrl);

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final IProfileRepository repository;
  final GetUserProfileUseCase getUserProfileUseCase;
  final UpdateProfileUseCase updateProfileUseCase;
  final UploadProfilePictureUseCase uploadProfilePictureUseCase;
  final DeleteProfilePictureUseCase deleteProfilePictureUseCase;
  final ProfileSessionSyncBus profileSessionSyncBus;
  final MediaUrlResolver mediaUrlResolver;
  final AvatarImageEvictor _evictImageUrl;

  int _loadSeq = 0;
  StreamSubscription<UserProfile>? _updatesSub;
  StreamSubscription<void>? _refreshRequestSub;

  ProfileBloc({
    required this.repository,
    required this.getUserProfileUseCase,
    required this.updateProfileUseCase,
    required this.uploadProfilePictureUseCase,
    required this.deleteProfilePictureUseCase,
    required this.profileSessionSyncBus,
    required this.mediaUrlResolver,
    AvatarImageEvictor? evictImageUrl,
  }) : _evictImageUrl = evictImageUrl ?? _defaultEvictImageUrl,
       super(_seedInitialState(repository)) {
    on<ProfileLoadRequested>(_onLoadRequested);
    on<ProfileUpdateSubmitted>(_onUpdateSubmitted);
    on<ProfileAvatarUploadRequested>(_onAvatarUploadRequested);
    on<ProfileAvatarDeleteRequested>(_onAvatarDeleteRequested);
    on<ProfileUpdatedFromStream>(_onUpdatedFromStream);
    on<ProfileFeedbackCleared>(_onFeedbackCleared);

    _updatesSub = repository.profileUpdates.listen((updated) {
      add(ProfileUpdatedFromStream(updated));
    });
    _refreshRequestSub = profileSessionSyncBus.refreshRequests.listen((_) {
      add(const ProfileLoadRequested(forceRefresh: true));
    });
  }

  static Future<void> _defaultEvictImageUrl(String resolvedUrl) async {
    try {
      await NetworkImage(resolvedUrl).evict();
    } catch (_) {}
  }

  static ProfileState _seedInitialState(IProfileRepository repository) {
    final snapshot = readSyncCachedRepo<UserProfile>(repository);
    if (snapshot != null && snapshot.items.isNotEmpty) {
      return ProfileState(
        status: ProfileStatus.loaded,
        profile: snapshot.items.first,
      );
    }
    return const ProfileState();
  }

  Future<void> _onLoadRequested(
    ProfileLoadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final seq = ++_loadSeq;
    final hasExisting = state.profile != null;

    if (hasExisting) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(state.clearedFeedback().copyWith(status: ProfileStatus.loading));
    }

    final result = await getUserProfileUseCase(
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) {
        if (hasExisting) {
          emit(
            state.copyWith(
              isRefreshing: false,
              actionOrigin: ProfileActionOrigin.load,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        } else {
          emit(
            state.copyWith(
              status: ProfileStatus.error,
              isRefreshing: false,
              actionOrigin: ProfileActionOrigin.load,
              actionError: FieldUpdate<String?>(failure.message),
              actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
            ),
          );
        }
      },
      (profile) {
        emit(
          state.copyWith(
            status: ProfileStatus.loaded,
            profile: FieldUpdate<UserProfile?>(profile),
            isRefreshing: false,
          ),
        );
      },
    );
  }

  Future<void> _onUpdateSubmitted(
    ProfileUpdateSubmitted event,
    Emitter<ProfileState> emit,
  ) async {
    emit(
      state
          .clearedFeedback(origin: ProfileActionOrigin.updateProfile)
          .copyWith(isSavingProfile: true),
    );

    final result = await updateProfileUseCase(event.params);

    result.fold(
      (failure) {
        final fieldErrors = failure is ValidationFailure
            ? (failure.fieldErrors ?? const <String, List<String>>{})
            : const <String, List<String>>{};
        emit(
          state.copyWith(
            isSavingProfile: false,
            actionOrigin: ProfileActionOrigin.updateProfile,
            actionError: FieldUpdate<String?>(failure.message),
            fieldErrors: fieldErrors,
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (updated) {
        emit(
          state.copyWith(
            status: ProfileStatus.loaded,
            profile: FieldUpdate<UserProfile?>(updated),
            isSavingProfile: false,
            actionOrigin: ProfileActionOrigin.updateProfile,
            actionMessage: const FieldUpdate<String?>('profileUpdated'),
            fieldErrors: const {},
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onAvatarUploadRequested(
    ProfileAvatarUploadRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final previousPictureUrl = state.profile?.pictureUrl;
    final previousCacheVersion = state.avatarCacheVersion;

    emit(
      state
          .clearedFeedback(origin: ProfileActionOrigin.uploadAvatar)
          .copyWith(isUploadingAvatar: true),
    );

    final result = await uploadProfilePictureUseCase(event.input);

    await result.fold<Future<void>>(
      (failure) async {
        emit(
          state.copyWith(
            isUploadingAvatar: false,
            actionOrigin: ProfileActionOrigin.uploadAvatar,
            actionError: FieldUpdate<String?>(failure.message),
            mediaErrorCode: failure is MediaInputFailure
                ? FieldUpdate<MediaInputErrorCode?>(failure.code)
                : const FieldUpdate(null),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (updated) async {
        await _evictPreviousAvatar(previousPictureUrl, previousCacheVersion);
        final nextVersion = DateTime.now().millisecondsSinceEpoch.toString();
        emit(
          state.copyWith(
            status: ProfileStatus.loaded,
            profile: FieldUpdate<UserProfile?>(updated),
            isUploadingAvatar: false,
            avatarCacheVersion: FieldUpdate<String?>(nextVersion),
            actionOrigin: ProfileActionOrigin.uploadAvatar,
            actionMessage: const FieldUpdate<String?>('avatarUploaded'),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _onAvatarDeleteRequested(
    ProfileAvatarDeleteRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final previousPictureUrl = state.profile?.pictureUrl;
    final previousCacheVersion = state.avatarCacheVersion;

    emit(
      state
          .clearedFeedback(origin: ProfileActionOrigin.deleteAvatar)
          .copyWith(isUploadingAvatar: true),
    );

    final result = await deleteProfilePictureUseCase();

    await result.fold<Future<void>>(
      (failure) async {
        emit(
          state.copyWith(
            isUploadingAvatar: false,
            actionOrigin: ProfileActionOrigin.deleteAvatar,
            actionError: FieldUpdate<String?>(failure.message),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
      (updated) async {
        await _evictPreviousAvatar(previousPictureUrl, previousCacheVersion);
        emit(
          state.copyWith(
            status: ProfileStatus.loaded,
            profile: FieldUpdate<UserProfile?>(updated),
            isUploadingAvatar: false,
            avatarCacheVersion: const FieldUpdate<String?>(null),
            actionOrigin: ProfileActionOrigin.deleteAvatar,
            actionMessage: const FieldUpdate<String?>('avatarDeleted'),
            actionTimestamp: FieldUpdate<DateTime?>(DateTime.now()),
          ),
        );
      },
    );
  }

  Future<void> _evictPreviousAvatar(
    String? rawUrl,
    String? previousCacheVersion,
  ) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) return;
    final bareResolved = mediaUrlResolver.resolve(rawUrl);
    if (bareResolved != null) {
      await _evictImageUrl(bareResolved);
    }
    if (previousCacheVersion != null && previousCacheVersion.isNotEmpty) {
      final bustedResolved = mediaUrlResolver.resolve(
        rawUrl,
        cacheBustVersion: previousCacheVersion,
      );
      if (bustedResolved != null && bustedResolved != bareResolved) {
        await _evictImageUrl(bustedResolved);
      }
    }
  }

  void _onUpdatedFromStream(
    ProfileUpdatedFromStream event,
    Emitter<ProfileState> emit,
  ) {
    if (state.profile == event.profile &&
        state.status == ProfileStatus.loaded) {
      return;
    }
    emit(
      state.copyWith(
        status: ProfileStatus.loaded,
        profile: FieldUpdate<UserProfile?>(event.profile),
        isRefreshing: false,
      ),
    );
  }

  void _onFeedbackCleared(
    ProfileFeedbackCleared event,
    Emitter<ProfileState> emit,
  ) {
    emit(state.clearedFeedback());
  }

  @override
  Future<void> close() async {
    await _updatesSub?.cancel();
    await _refreshRequestSub?.cancel();
    return super.close();
  }
}
