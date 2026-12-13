import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/auth/profile_session_sync_bus.dart';
import 'package:grey_board/core/cache/sync_cache_provider.dart';
import 'package:grey_board/core/constants/media_limits.dart';
import 'package:grey_board/core/constants/storage_keys.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/network/api_client.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/profile/data/datasources/profile_local_data_source.dart';
import 'package:grey_board/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:grey_board/features/profile/data/models/user_profile_model.dart';
import 'package:grey_board/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:grey_board/features/profile/domain/entities/avatar_upload_input.dart';
import 'package:grey_board/features/profile/domain/entities/user_profile.dart';
import 'package:grey_board/features/profile/domain/repositories/i_profile_repository.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock implements IProfileRemoteDataSource {}

class _MockTokenStorage extends Mock implements ITokenStorage {}

class _CallbackAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _CallbackAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) => onFetch(options);

  @override
  void close({bool force = false}) {}
}

class _FakeApiClient extends Fake implements ApiClient {
  @override
  final Dio dio;

  _FakeApiClient(this.dio);
}

void main() {
  late Directory hiveDir;
  late StorageService storageService;
  late ProfileLocalDataSourceImpl localDataSource;
  late _MockRemoteDataSource remoteDataSource;
  late _MockTokenStorage tokenStorage;
  late ProfileSessionSyncBus syncBus;
  late ProfileRepositoryImpl repository;

  const sampleModel = UserProfileModel(
    userId: 'user-1',
    firstName: 'Omar',
    lastName: 'Hassan',
    email: 'omar@fcai.edu.eg',
    phoneNumber: '+201012345678',
    country: 'Egypt',
    title: 'Student',
    pictureUrl: '/uploads/profile-pictures/user-1/avatar.jpg',
  );

  setUpAll(() {
    registerFallbackValue(
      UpdateProfileParams(
        firstName: 'A',
        lastName: 'B',
        country: 'Egypt',
        dateOfBirth: DateTime(2000, 1, 1),
      ),
    );
    registerFallbackValue(
      const AvatarUploadInput(filePath: 'a.jpg', fileName: 'a.jpg'),
    );
    registerFallbackValue(
      const ChangePasswordParams(
        currentPassword: 'old',
        newPassword: 'NewPassword1!',
        confirmNewPassword: 'NewPassword1!',
      ),
    );
  });

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('gb_profile_repo_test_');
    Hive.init(hiveDir.path);
    storageService = StorageService();
    storageService.resetForTest();
    await storageService.initEncryption(
      // bypassed for unit test speed
      _MockSecureStorage(),
      bypassEncryptionForTest: true,
    );
    storageService.registerUserBox(StorageKeys.profileBox);
    await storageService.initGlobal(skipInitFlutter: true);
    await storageService.openUserBoxes('user-1');

    localDataSource = ProfileLocalDataSourceImpl(
      storageService: storageService,
    );
    remoteDataSource = _MockRemoteDataSource();
    tokenStorage = _MockTokenStorage();
    syncBus = ProfileSessionSyncBus();

    when(
      () => tokenStorage.updateUserSummary(
        fullName: any(named: 'fullName'),
        email: any(named: 'email'),
      ),
    ).thenAnswer((_) async {});

    repository = ProfileRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      storageService: storageService,
      tokenStorage: tokenStorage,
      profileSessionSyncBus: syncBus,
    );
  });

  tearDown(() async {
    syncBus.dispose();
    await Hive.close();
    storageService.resetForTest();
    if (await hiveDir.exists()) {
      await hiveDir.delete(recursive: true);
    }
  });

  group('ProfileRepositoryImpl', () {
    test('implements SyncCachedRepository for 0ms reads & respects Rule 10 fetch-once + concurrent dedup', () async {
      expect(readSyncCachedRepo<UserProfile>(repository), isNull);

      var remoteCalls = 0;
      final completer = Completer<UserProfileModel>();
      when(() => remoteDataSource.getProfile()).thenAnswer((_) {
        remoteCalls++;
        return completer.future;
      });

      final f1 = repository.getProfile();
      final f2 = repository.getProfile();
      completer.complete(sampleModel);

      final results = await Future.wait([f1, f2]);
      expect(remoteCalls, equals(1));
      expect(results[0].isRight(), isTrue);
      expect(results[1].isRight(), isTrue);

      // Subsequent call in same session hits cache without calling remote.
      final cachedAgain = await repository.getProfile();
      expect(cachedAgain.isRight(), isTrue);
      expect(remoteCalls, equals(1));

      // 0ms synchronous cache snapshot is now seedable.
      final snapshot = readSyncCachedRepo<UserProfile>(repository);
      expect(snapshot, isNotNull);
      expect(snapshot!.items.single.fullName, equals('Omar Hassan'));

      // Resetting hydration allows a fresh remote fetch.
      repository.resetHydration();
      when(() => remoteDataSource.getProfile()).thenAnswer((_) async {
        remoteCalls++;
        return sampleModel;
      });
      await repository.getProfile();
      expect(remoteCalls, equals(2));
    });

    test(
      'aborts and discards response when activeUserId changes mid-flight',
      () async {
        final completer = Completer<UserProfileModel>();
        when(() => remoteDataSource.getProfile()).thenAnswer((_) {
          return completer.future;
        });

        final future = repository.getProfile();
        await storageService.switchUser('user-2');
        completer.complete(sampleModel);

        final result = await future;
        expect(result.isLeft(), isTrue);
        expect(localDataSource.getCachedProfile(), isNull);
        verifyNever(
          () => tokenStorage.updateUserSummary(
            fullName: any(named: 'fullName'),
            email: any(named: 'email'),
          ),
        );
      },
    );

    test('publishes ProfileSessionSyncBus event and updates ITokenStorage on updateProfile', () async {
      final syncedEvents = <ProfileIdentitySyncEvent>[];
      final sub = syncBus.stream.listen(syncedEvents.add);
      addTearDown(sub.cancel);

      const updatedModel = UserProfileModel(
        userId: 'user-1',
        firstName: 'Omar',
        lastName: 'Ali',
        email: 'omar@fcai.edu.eg',
        country: 'Egypt',
      );
      when(() => remoteDataSource.updateProfile(any()))
          .thenAnswer((_) async => updatedModel);

      final result = await repository.updateProfile(
        UpdateProfileParams(
          firstName: 'Omar',
          lastName: 'Ali',
          country: 'Egypt',
          dateOfBirth: DateTime(2000, 1, 1),
        ),
      );

      expect(result.isRight(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(syncedEvents, hasLength(1));
      expect(syncedEvents.single.fullName, equals('Omar Ali'));
      verify(
        () => tokenStorage.updateUserSummary(
          fullName: 'Omar Ali',
          email: 'omar@fcai.edu.eg',
        ),
      ).called(1);
    });

    test('maps 409 Conflict to inline phoneNumber / newEmail ValidationFailure and wrong current password to currentPassword field', () async {
      when(() => remoteDataSource.updateProfile(any())).thenThrow(
        const ServerException(
          "A User with phone number '+2010' already exists.",
          statusCode: 409,
        ),
      );
      final phoneConflict = await repository.updateProfile(
        UpdateProfileParams(
          firstName: 'Omar',
          lastName: 'Hassan',
          phoneNumber: '+2010',
          country: 'Egypt',
          dateOfBirth: DateTime(2000, 1, 1),
        ),
      );
      expect(
        phoneConflict.fold((l) => l, (_) => null),
        isA<ValidationFailure>().having(
          (f) => f.fieldErrors?['phoneNumber'],
          'phoneNumber errors',
          isNotEmpty,
        ),
      );

      when(() => remoteDataSource.changeEmail(any())).thenThrow(
        const ServerException(
          "A user with email 'taken@fcai.edu.eg' already exists.",
          statusCode: 409,
        ),
      );
      final emailConflict = await repository.changeEmail('taken@fcai.edu.eg');
      expect(
        emailConflict.fold((l) => l, (_) => null),
        isA<ValidationFailure>().having(
          (f) => f.fieldErrors?['newEmail'],
          'newEmail errors',
          isNotEmpty,
        ),
      );

      when(() => remoteDataSource.changePassword(any())).thenThrow(
        const ServerException(
          'The current password is incorrect.',
          statusCode: 400,
        ),
      );
      final wrongPw = await repository.changePassword(
        const ChangePasswordParams(
          currentPassword: 'wrong',
          newPassword: 'NewPassword1!',
          confirmNewPassword: 'NewPassword1!',
        ),
      );
      expect(
        wrongPw.fold((l) => l, (_) => null),
        isA<ValidationFailure>().having(
          (f) => f.fieldErrors?['currentPassword'],
          'currentPassword errors',
          isNotEmpty,
        ),
      );
    });

    test('ProfileRemoteDataSourceImpl enforces 5 MB avatar cap and uses multipart field "file"', () async {
      late RequestOptions capturedOptions;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode({
            'statusCode': 200,
            'success': true,
            'data': {
              'userId': 'user-1',
              'firstName': 'Omar',
              'lastName': 'Hassan',
              'email': 'omar@fcai.edu.eg',
              'pictureUrl': '/uploads/profile-pictures/user-1/new.png',
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final remote = ProfileRemoteDataSourceImpl(
        apiClient: _FakeApiClient(dio),
      );
      final realRepo = ProfileRepositoryImpl(
        localDataSource: localDataSource,
        remoteDataSource: remote,
        storageService: storageService,
        tokenStorage: tokenStorage,
        profileSessionSyncBus: syncBus,
      );

      // Over 5 MB PNG fails client-side validation with MediaInputFailure(fileTooLarge).
      final oversized = Uint8List(MediaLimits.maxProfilePictureBytes + 1)
        ..setRange(0, 8, [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
      final overResult = await realRepo.uploadProfilePicture(
        AvatarUploadInput(
          filePath: 'big.png',
          fileName: 'big.png',
          bytes: oversized,
        ),
      );
      expect(
        overResult.fold((l) => l, (_) => null),
        isA<MediaInputFailure>().having(
          (f) => f.code,
          'code',
          MediaInputErrorCode.fileTooLarge,
        ),
      );

      // Valid tiny PNG succeeds and uses field name 'file'.
      final validPng = Uint8List.fromList([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0x00,
        0x00,
        0x00,
        0x0D,
      ]);
      final okResult = await realRepo.uploadProfilePicture(
        AvatarUploadInput(
          filePath: 'avatar.png',
          fileName: 'avatar.png',
          bytes: validPng,
        ),
      );
      expect(okResult.isRight(), isTrue);
      final formData = capturedOptions.data as FormData;
      expect(formData.files.single.key, equals('file'));
    });
  });
}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}
