import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/profile_session_sync_bus.dart';
import 'package:grey_board/core/cache/sync_cache_provider.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/utils/media_url_resolver.dart';
import 'package:grey_board/features/profile/domain/entities/avatar_upload_input.dart';
import 'package:grey_board/features/profile/domain/entities/user_profile.dart';
import 'package:grey_board/features/profile/domain/repositories/i_profile_repository.dart';
import 'package:grey_board/features/profile/domain/usecases/delete_profile_picture_usecase.dart';
import 'package:grey_board/features/profile/domain/usecases/get_user_profile_usecase.dart';
import 'package:grey_board/features/profile/domain/usecases/update_profile_usecase.dart';
import 'package:grey_board/features/profile/domain/usecases/upload_profile_picture_usecase.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_event.dart';
import 'package:grey_board/features/profile/presentation/bloc/profile_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepo extends Mock
    implements IProfileRepository, SyncCachedRepository<UserProfile> {}

void main() {
  late _MockProfileRepo repo;
  late ProfileSessionSyncBus syncBus;
  late StreamController<UserProfile> updatesController;
  late List<String> evictedUrls;

  const baseProfile = UserProfile(
    userId: 'u-1',
    firstName: 'Omar',
    lastName: 'Hassan',
    email: 'omar@fcai.edu.eg',
    country: 'Egypt',
    pictureUrl: '/uploads/profile-pictures/u-1/old.jpg',
  );

  setUpAll(() {
    registerFallbackValue(
      UpdateProfileParams(
        firstName: 'Omar',
        lastName: 'Hassan',
        country: 'Egypt',
        dateOfBirth: DateTime(2000, 1, 1),
      ),
    );
    registerFallbackValue(
      const AvatarUploadInput(filePath: 'a.jpg', fileName: 'a.jpg'),
    );
  });

  setUp(() {
    repo = _MockProfileRepo();
    syncBus = ProfileSessionSyncBus();
    updatesController = StreamController<UserProfile>.broadcast();
    evictedUrls = <String>[];

    when(() => repo.profileUpdates).thenAnswer((_) => updatesController.stream);
    when(() => repo.getCachedSync()).thenReturn(null);
  });

  tearDown(() async {
    await updatesController.close();
    syncBus.dispose();
  });

  ProfileBloc buildBloc() => ProfileBloc(
    repository: repo,
    getUserProfileUseCase: GetUserProfileUseCase(repo),
    updateProfileUseCase: UpdateProfileUseCase(repo),
    uploadProfilePictureUseCase: UploadProfilePictureUseCase(repo),
    deleteProfilePictureUseCase: DeleteProfilePictureUseCase(repo),
    profileSessionSyncBus: syncBus,
    mediaUrlResolver: const MediaUrlResolver(),
    evictImageUrl: (url) async => evictedUrls.add(url),
  );

  group('ProfileBloc', () {
    test('seeds initial state synchronously when cache snapshot exists', () {
      when(() => repo.getCachedSync())
          .thenReturn(const SyncCacheSnapshot([baseProfile], isHydrated: true));

      final bloc = buildBloc();
      expect(bloc.state.status, equals(ProfileStatus.loaded));
      expect(bloc.state.profile, equals(baseProfile));
      bloc.close();
    });

    blocTest<ProfileBloc, ProfileState>(
      'discards stale response via _loadSeq when a newer ProfileLoadRequested completes first',
      build: () {
        var call = 0;
        when(() => repo.getProfile(forceRefresh: any(named: 'forceRefresh')))
            .thenAnswer((_) async {
              call++;
              if (call == 1) {
                await Future<void>.delayed(const Duration(milliseconds: 40));
                return Right(baseProfile.copyWith(firstName: 'Stale'));
              }
              await Future<void>.delayed(const Duration(milliseconds: 5));
              return Right(baseProfile.copyWith(firstName: 'Fresh'));
            });
        return buildBloc();
      },
      act: (bloc) async {
        bloc.add(const ProfileLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 2));
        bloc.add(const ProfileLoadRequested(forceRefresh: true));
        await Future<void>.delayed(const Duration(milliseconds: 60));
      },
      expect: () => [
        isA<ProfileState>().having(
          (s) => s.status,
          'status',
          ProfileStatus.loading,
        ),
        isA<ProfileState>()
            .having((s) => s.status, 'status', ProfileStatus.loaded)
            .having((s) => s.profile?.firstName, 'firstName', 'Fresh'),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'evicts previous avatar URL and sets avatarCacheVersion on upload',
      build: () {
        when(
          () => repo.getCachedSync(),
        ).thenReturn(const SyncCacheSnapshot([baseProfile], isHydrated: true));
        when(() => repo.uploadProfilePicture(any())).thenAnswer(
          (_) async => const Right(
            UserProfile(
              userId: 'u-1',
              firstName: 'Omar',
              lastName: 'Hassan',
              email: 'omar@fcai.edu.eg',
              country: 'Egypt',
              pictureUrl: '/uploads/profile-pictures/u-1/new.jpg',
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        const ProfileAvatarUploadRequested(
          AvatarUploadInput(filePath: 'new.jpg', fileName: 'new.jpg'),
        ),
      ),
      verify: (bloc) {
        expect(evictedUrls, hasLength(1));
        expect(
          evictedUrls.single,
          endsWith('/uploads/profile-pictures/u-1/old.jpg'),
        );
        expect(bloc.state.avatarCacheVersion, isNotNull);
        expect(
          bloc.state.actionOrigin,
          equals(ProfileActionOrigin.uploadAvatar),
        );
      },
    );

    blocTest<ProfileBloc, ProfileState>(
      'emits ValidationFailure fieldErrors on ProfileUpdateSubmitted failure',
      build: () {
        when(
          () => repo.getCachedSync(),
        ).thenReturn(const SyncCacheSnapshot([baseProfile], isHydrated: true));
        when(() => repo.updateProfile(any())).thenAnswer(
          (_) async => const Left(
            ValidationFailure(
              'Duplicate phone',
              fieldErrors: {
                'phoneNumber': ['Already exists'],
              },
            ),
          ),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(
        ProfileUpdateSubmitted(
          UpdateProfileParams(
            firstName: 'Omar',
            lastName: 'Hassan',
            phoneNumber: '+201012345678',
            country: 'Egypt',
            dateOfBirth: DateTime(2000, 1, 1),
          ),
        ),
      ),
      expect: () => [
        isA<ProfileState>()
            .having((s) => s.isSavingProfile, 'isSavingProfile', isTrue)
            .having(
              (s) => s.actionOrigin,
              'origin',
              ProfileActionOrigin.updateProfile,
            ),
        isA<ProfileState>()
            .having((s) => s.isSavingProfile, 'isSavingProfile', isFalse)
            .having(
              (s) => s.firstFieldError('phoneNumber'),
              'phoneNumber error',
              'Already exists',
            ),
      ],
    );
  });
}
