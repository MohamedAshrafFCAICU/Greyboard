import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/entities/social_auth_provider_type.dart';
import '../../domain/repositories/i_social_auth_provider.dart';

typedef WebAuthLauncher = Future<String> Function({
  required String url,
  required String callbackUrlScheme,
});

typedef GoogleIdTokenFetcher = Future<String?> Function();
typedef GoogleSignOutFn = Future<void> Function();

/// Native Google (`google_sign_in ^7.2.0`) and Microsoft OIDC PKCE
/// (`flutter_web_auth_2 ^6.1.0`) provider returning raw OIDC ID Token JWTs.
class SocialAuthProviderImpl implements ISocialAuthProvider {
  final Dio tokenExchangeDio;
  final WebAuthLauncher _webAuthLauncher;
  final GoogleIdTokenFetcher? _googleIdTokenFetcherOverride;
  final GoogleSignOutFn? _googleSignOutOverride;
  final String? _googleServerClientIdOverride;
  final String? _googleClientIdOverride;
  final String? _microsoftClientIdOverride;
  final String? _microsoftTenantIdOverride;
  final String? _microsoftRedirectUriOverride;

  bool _googleInitialized = false;

  SocialAuthProviderImpl({
    Dio? tokenExchangeDio,
    WebAuthLauncher? webAuthLauncher,
    GoogleIdTokenFetcher? googleIdTokenFetcher,
    GoogleSignOutFn? googleSignOut,
    String? googleServerClientId,
    String? googleClientId,
    String? microsoftClientId,
    String? microsoftTenantId,
    String? microsoftRedirectUri,
  }) : tokenExchangeDio =
           tokenExchangeDio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(seconds: 20),
               sendTimeout: const Duration(seconds: 20),
             ),
           ),
       _webAuthLauncher = webAuthLauncher ?? _defaultWebAuthLauncher,
       _googleIdTokenFetcherOverride = googleIdTokenFetcher,
       _googleSignOutOverride = googleSignOut,
       _googleServerClientIdOverride = googleServerClientId,
       _googleClientIdOverride = googleClientId,
       _microsoftClientIdOverride = microsoftClientId,
       _microsoftTenantIdOverride = microsoftTenantId,
       _microsoftRedirectUriOverride = microsoftRedirectUri;

  static Future<String> _defaultWebAuthLauncher({
    required String url,
    required String callbackUrlScheme,
  }) {
    return FlutterWebAuth2.authenticate(
      url: url,
      callbackUrlScheme: callbackUrlScheme,
    );
  }

  @override
  Future<Either<Failure, String>> getIdToken(SocialAuthProviderType provider) {
    switch (provider) {
      case SocialAuthProviderType.google:
        return _signInWithGoogle();
      case SocialAuthProviderType.microsoft:
        return _signInWithMicrosoft();
    }
  }

  Future<Either<Failure, String>> _signInWithGoogle() async {
    try {
      final String? idToken;
      if (_googleIdTokenFetcherOverride != null) {
        idToken = await _googleIdTokenFetcherOverride();
      } else {
        final serverClientId =
            _googleServerClientIdOverride ?? ApiConstants.googleServerClientId;
        final clientId = _googleClientIdOverride ?? ApiConstants.googleClientId;

        if (!_googleInitialized) {
          await GoogleSignIn.instance.initialize(
            clientId: (clientId != null && clientId.trim().isNotEmpty)
                ? clientId.trim()
                : null,
            serverClientId:
                (serverClientId != null && serverClientId.trim().isNotEmpty)
                ? serverClientId.trim()
                : null,
          );
          _googleInitialized = true;
        }

        final account = await GoogleSignIn.instance.authenticate(
          scopeHint: const <String>['openid', 'email', 'profile'],
        );
        idToken = account.authentication.idToken;
      }

      if (idToken == null || !_isValidJwtShape(idToken)) {
        return const Left(
          AuthFailure(
            'Google Sign-In did not return a valid ID token. Please check OAuth configuration.',
          ),
        );
      }

      return Right(idToken.trim());
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return const Left(AuthCancelledFailure());
      }
      AppLogger.warning(
        '[SocialAuth] Google Sign-In error (${e.code.name}): '
        '${AppLogger.describeError(e)}',
      );
      return Left(
        AuthFailure(
          e.description?.trim().isNotEmpty == true
              ? e.description!.trim()
              : 'Google Sign-In failed. Please try again.',
        ),
      );
    } on PlatformException catch (e) {
      final lower = '${e.code} ${e.message ?? ''}'.toLowerCase();
      if (lower.contains('cancel') || lower.contains('sign_in_canceled')) {
        return const Left(AuthCancelledFailure());
      }
      return Left(
        AuthFailure(e.message ?? 'Google Sign-In failed. Please try again.'),
      );
    } catch (e) {
      AppLogger.warning(
        '[SocialAuth] Unexpected Google Sign-In error: '
        '${AppLogger.describeError(e)}',
      );
      return const Left(
        AuthFailure('Google Sign-In failed. Please try again.'),
      );
    }
  }

  Future<Either<Failure, String>> _signInWithMicrosoft() async {
    final clientId =
        (_microsoftClientIdOverride ?? ApiConstants.microsoftClientId)?.trim();
    if (clientId == null || clientId.isEmpty) {
      return const Left(
        AuthFailure(
          'Microsoft Sign-In is not configured (missing MICROSOFT_CLIENT_ID).',
        ),
      );
    }

    final tenantId =
        (_microsoftTenantIdOverride ?? ApiConstants.microsoftTenantId).trim();
    final redirectUri =
        (_microsoftRedirectUriOverride ?? ApiConstants.microsoftRedirectUri)
            .trim();
    final parsedRedirect = Uri.tryParse(redirectUri);
    final callbackScheme = parsedRedirect?.scheme ?? 'com.fcai.greyboard';

    final codeVerifier = _generateRandomBase64Url(48);
    final codeChallenge = base64UrlEncode(
      sha256.convert(utf8.encode(codeVerifier)).bytes,
    ).replaceAll('=', '');
    final expectedState = _generateRandomBase64Url(24);

    final authorizeUri = Uri.https(
      'login.microsoftonline.com',
      '/$tenantId/oauth2/v2.0/authorize',
      <String, String>{
        'client_id': clientId,
        'response_type': 'code',
        'redirect_uri': redirectUri,
        'response_mode': 'query',
        'scope': 'openid profile email',
        'state': expectedState,
        'code_challenge': codeChallenge,
        'code_challenge_method': 'S256',
        'prompt': 'select_account',
      },
    );

    try {
      final callbackUrl = await _webAuthLauncher(
        url: authorizeUri.toString(),
        callbackUrlScheme: callbackScheme,
      );

      final callbackUri = Uri.parse(callbackUrl);
      final errorParam = callbackUri.queryParameters['error'];
      if (errorParam != null && errorParam.isNotEmpty) {
        if (errorParam == 'access_denied') {
          return const Left(AuthCancelledFailure());
        }
        final desc = callbackUri.queryParameters['error_description'];
        return Left(AuthFailure(desc ?? 'Microsoft Sign-In failed.'));
      }

      // CSRF protection: verify returned state matches generated cryptographic state.
      final returnedState = callbackUri.queryParameters['state'];
      if (returnedState == null || returnedState != expectedState) {
        return const Left(
          AuthFailure(
            'Microsoft Sign-In state validation failed. Please try again.',
          ),
        );
      }

      final code = callbackUri.queryParameters['code']?.trim();
      if (code == null || code.isEmpty) {
        return const Left(
          AuthFailure(
            'Microsoft Sign-In did not return an authorization code.',
          ),
        );
      }

      final tokenResponse = await tokenExchangeDio.post<Map<String, dynamic>>(
        'https://login.microsoftonline.com/$tenantId/oauth2/v2.0/token',
        data: <String, String>{
          'client_id': clientId,
          'grant_type': 'authorization_code',
          'code': code,
          'redirect_uri': redirectUri,
          'code_verifier': codeVerifier,
          'scope': 'openid profile email',
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      final idToken = tokenResponse.data?['id_token']?.toString().trim();
      if (idToken == null || !_isValidJwtShape(idToken)) {
        return const Left(
          AuthFailure('Microsoft Sign-In did not return a valid ID token.'),
        );
      }

      return Right(idToken);
    } on PlatformException catch (e) {
      final lower = '${e.code} ${e.message ?? ''}'.toLowerCase();
      if (lower.contains('cancel') || lower.contains('canceled')) {
        return const Left(AuthCancelledFailure());
      }
      return Left(
        AuthFailure(e.message ?? 'Microsoft Sign-In failed. Please try again.'),
      );
    } on DioException catch (e) {
      AppLogger.warning(
        '[SocialAuth] Microsoft token exchange error: '
        '${AppLogger.describeError(e)}',
      );
      return const Left(
        AuthFailure('Unable to complete Microsoft Sign-In. Please try again.'),
      );
    } catch (e) {
      final lower = e.toString().toLowerCase();
      if (lower.contains('cancel')) {
        return const Left(AuthCancelledFailure());
      }
      AppLogger.warning(
        '[SocialAuth] Unexpected Microsoft Sign-In error: '
        '${AppLogger.describeError(e)}',
      );
      return const Left(
        AuthFailure('Microsoft Sign-In failed. Please try again.'),
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (_googleSignOutOverride != null) {
        await _googleSignOutOverride();
        return;
      }
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {
      // Best-effort SSO sign-out; local wipe must still complete.
    }
  }

  static bool _isValidJwtShape(String token) {
    final trimmed = token.trim();
    if (trimmed.isEmpty) return false;
    final parts = trimmed.split('.');
    return parts.length == 3 && parts.every((p) => p.isNotEmpty);
  }

  static String _generateRandomBase64Url(int byteLength) {
    final random = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }
}
