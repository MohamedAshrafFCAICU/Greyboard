import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/features/auth/data/datasources/social_auth_provider_impl.dart';
import 'package:grey_board/features/auth/domain/entities/social_auth_provider_type.dart';

class _RecordingAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return ResponseBody.fromString(
      jsonEncode({'id_token': 'header.payload.signature'}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('SocialAuthProviderImpl', () {
    test('rejects Microsoft callback when returned state mismatches (CSRF protection)', () async {
      final provider = SocialAuthProviderImpl(
        microsoftClientId: 'ms-client-id',
        microsoftTenantId: 'common',
        microsoftRedirectUri: 'com.fcai.greyboard://auth',
        webAuthLauncher: ({required url, required callbackUrlScheme}) async {
          final authUri = Uri.parse(url);
          expect(authUri.queryParameters['prompt'], equals('select_account'));
          expect(
            authUri.queryParameters['code_challenge_method'],
            equals('S256'),
          );
          return 'com.fcai.greyboard://auth?code=auth-code-1&state=tampered-state';
        },
      );

      final result = await provider.getIdToken(
        SocialAuthProviderType.microsoft,
      );
      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure, isA<AuthFailure>());
        expect(failure.message, contains('state'));
      }, (_) => fail('Expected failure'));
    });

    test('exchanges Microsoft code with formUrlEncodedContentType when state matches', () async {
      final adapter = _RecordingAdapter();
      final tokenDio = Dio()..httpClientAdapter = adapter;

      final provider = SocialAuthProviderImpl(
        tokenExchangeDio: tokenDio,
        microsoftClientId: 'ms-client-id',
        microsoftTenantId: 'common',
        microsoftRedirectUri: 'com.fcai.greyboard://auth',
        webAuthLauncher: ({required url, required callbackUrlScheme}) async {
          final state = Uri.parse(url).queryParameters['state'];
          expect(callbackUrlScheme, equals('com.fcai.greyboard'));
          return 'com.fcai.greyboard://auth?code=auth-code-1&state=$state';
        },
      );

      final result = await provider.getIdToken(
        SocialAuthProviderType.microsoft,
      );
      expect(result.isRight(), isTrue);
      expect(result.getOrElse(() => ''), equals('header.payload.signature'));
      expect(
        adapter.lastOptions?.contentType,
        equals(Headers.formUrlEncodedContentType),
      );
    });

    test('maps Google cancellation to AuthCancelledFailure cleanly', () async {
      final provider = SocialAuthProviderImpl(
        googleIdTokenFetcher: () async {
          throw const GoogleSignInException(
            code: GoogleSignInExceptionCode.canceled,
            description: 'User canceled',
          );
        },
      );

      final result = await provider.getIdToken(SocialAuthProviderType.google);
      expect(result.isLeft(), isTrue);
      result.fold(
        (failure) => expect(failure, isA<AuthCancelledFailure>()),
        (_) => fail('Expected AuthCancelledFailure'),
      );
    });
  });
}
