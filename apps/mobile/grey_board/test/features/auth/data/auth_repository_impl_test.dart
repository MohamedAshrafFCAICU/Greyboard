import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/auth/i_token_storage.dart';
import 'package:grey_board/core/errors/exceptions.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/network/auth_event_bus.dart';
import 'package:grey_board/core/services/session_manager.dart';
import 'package:grey_board/core/services/storage_service.dart';
import 'package:grey_board/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:grey_board/features/auth/data/models/auth_tokens_model.dart';
import 'package:grey_board/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:grey_board/features/auth/domain/entities/social_auth_provider_type.dart';
import 'package:grey_board/features/auth/domain/repositories/i_social_auth_provider.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock implements IAuthRemoteDataSource {}

class _MockSocialProvider extends Mock implements ISocialAuthProvider {}

class _MockTokenStorage extends Mock implements ITokenStorage {}

class _MockSessionManager extends Mock implements SessionManager {}

class _MockStorageService extends Mock implements StorageService {}

String _jwtFor({required String uid, required String role}) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256"}'));
  final body = base64Url.encode(
    utf8.encode(jsonEncode({'uid': uid, 'role': role})),
  );
  return '$header.$body.sig';
}

void main() {
  late _MockRemoteDataSource remote;
  late _MockSocialProvider social;
  late _MockTokenStorage tokenStorage;
  late _MockSessionManager sessionManager;
  late _MockStorageService storageService;
  late AuthEventBus eventBus;
  late AuthRepositoryImpl repository;

  setUp(() {
    remote = _MockRemoteDataSource();
    social = _MockSocialProvider();
    tokenStorage = _MockTokenStorage();
    sessionManager = _MockSessionManager();
    storageService = _MockStorageService();
    eventBus = AuthEventBus();

    when(() => sessionManager.storageService).thenReturn(storageService);
    when(() => storageService.deleteUserBoxes(any())).thenAnswer((_) async {});
    when(() => sessionManager.switchUserSession(any()))
        .thenAnswer((_) async {});
    when(() => sessionManager.logoutAndWipe()).thenAnswer((_) async {});
    when(() => social.signOut()).thenAnswer((_) async {});
    when(() => tokenStorage.clearPendingEphemeralUserId())
        .thenAnswer((_) async {});
    when(() => tokenStorage.clearTokens()).thenAnswer((_) async {});

    repository = AuthRepositoryImpl(
      remoteDataSource: remote,
      socialAuthProvider: social,
      tokenStorage: tokenStorage,
      sessionManager: sessionManager,
      authEventBus: eventBus,
    );
  });

  tearDown(() => eventBus.dispose());

  group('AuthRepositoryImpl', () {
    test('restoreLocalSession wipes orphaned ephemeral user boxes and restores locally with zero network calls', () async {
      when(() => tokenStorage.getPendingEphemeralUserId())
          .thenAnswer((_) async => 'old-ephemeral-uid');
      when(() => tokenStorage.readSessionSnapshot()).thenAnswer(
        (_) async => StoredSessionSnapshot(
          accessToken: _jwtFor(uid: 'u-1', role: 'User'),
          refreshToken: 'ref-1',
          userId: 'u-1',
          userFullName: 'Sara Ali',
          email: 'sara@fcai.edu.eg',
          role: 'User',
          rememberMe: true,
          needsProfileCompletion: false,
        ),
      );

      final result = await repository.restoreLocalSession();

      verify(() => storageService.deleteUserBoxes('old-ephemeral-uid'))
          .called(1);
      verify(() => tokenStorage.clearPendingEphemeralUserId()).called(1);
      verify(() => sessionManager.switchUserSession('u-1')).called(1);
      verifyZeroInteractions(remote);
      expect(result.isRight(), isTrue);
      expect(result.getOrElse(() => null)?.userId, equals('u-1'));
    });

    test('login extracts uid from JWT, saves session, and calls switchUserSession before returning', () async {
      final jwt = _jwtFor(uid: 'uid-77', role: 'Admin');
      when(() => remote.login(username: 'admin', password: 'pw')).thenAnswer(
        (_) async => AuthTokensModel(
          accessToken: jwt,
          refreshToken: 'ref-77',
          userFullName: 'Sys Admin',
          email: 'admin@greyboard.com',
          role: 'Admin',
        ),
      );
      when(
        () => tokenStorage.saveSession(
          accessToken: jwt,
          refreshToken: 'ref-77',
          userId: 'uid-77',
          userFullName: 'Sys Admin',
          email: 'admin@greyboard.com',
          role: 'Admin',
          expiresAt: null,
          rememberMe: true,
          needsProfileCompletion: false,
        ),
      ).thenAnswer((_) async {});

      final result = await repository.login(
        username: 'admin',
        password: 'pw',
        rememberMe: true,
      );

      expect(result.isRight(), isTrue);
      final session = result.getOrElse(() => throw StateError('missing'));
      expect(session.isAdmin, isTrue);
      verifyInOrder([
        () => tokenStorage.saveSession(
          accessToken: jwt,
          refreshToken: 'ref-77',
          userId: 'uid-77',
          userFullName: 'Sys Admin',
          email: 'admin@greyboard.com',
          role: 'Admin',
          expiresAt: null,
          rememberMe: true,
          needsProfileCompletion: false,
        ),
        () => sessionManager.switchUserSession('uid-77'),
      ]);
    });

    test('externalLogin maps ServerException validation errors to ValidationFailure', () async {
      when(() => social.getIdToken(SocialAuthProviderType.google))
          .thenAnswer((_) async => const Right('a.b.c'));
      when(
        () => remote.externalLogin(
          provider: SocialAuthProviderType.google,
          idToken: 'a.b.c',
        ),
      ).thenThrow(
        const ServerException(
          'Validation failed',
          statusCode: 400,
          validationErrors: {
            'Email': ['Email invalid'],
          },
        ),
      );

      final result = await repository.externalLogin(
        provider: SocialAuthProviderType.google,
        rememberMe: false,
      );

      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure, isA<ValidationFailure>());
        expect((failure as ValidationFailure).fieldErrors?['Email'], [
          'Email invalid',
        ]);
      }, (_) => fail('Expected failure'));
    });

    test(
      'login maps EmailNotConfirmedException to EmailNotConfirmedFailure',
      () async {
        when(() => remote.login(username: 'omar', password: 'Password1!'))
            .thenThrow(const EmailNotConfirmedException());

        final result = await repository.login(
          username: 'omar',
          password: 'Password1!',
          rememberMe: false,
        );

        expect(result.isLeft(), isTrue);
        result.fold(
          (failure) => expect(failure, isA<EmailNotConfirmedFailure>()),
          (_) => fail('Expected EmailNotConfirmedFailure'),
        );
      },
    );

    test(
      'logout advances sessionEpoch before signing out SSO and wiping session',
      () async {
        final startEpoch = eventBus.sessionEpoch;
        await repository.logout();
        expect(eventBus.sessionEpoch, greaterThan(startEpoch));
        verifyInOrder([
          () => social.signOut(),
          () => sessionManager.logoutAndWipe(),
        ]);
      },
    );
  });
}
