import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/storage_keys.dart';

/// Decoupled token persistence contract used by `core/network` and
/// [SessionManager] so core infrastructure has zero coupling to `features/auth`.
abstract class ITokenStorage {
  Future<String?> getAccessToken();

  Future<String?> getRefreshToken();

  Future<void> saveTokens({required String accessToken, String? refreshToken});

  Future<void> clearTokens();
}

/// Default [ITokenStorage] backed by [FlutterSecureStorage] and [StorageKeys].
class SecureTokenStorage implements ITokenStorage {
  final FlutterSecureStorage secureStorage;

  const SecureTokenStorage({required this.secureStorage});

  @override
  Future<String?> getAccessToken() {
    return secureStorage.read(key: StorageKeys.accessTokenKey);
  }

  @override
  Future<String?> getRefreshToken() {
    return secureStorage.read(key: StorageKeys.refreshTokenKey);
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await secureStorage.write(
      key: StorageKeys.accessTokenKey,
      value: accessToken,
    );
    if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      await secureStorage.write(
        key: StorageKeys.refreshTokenKey,
        value: refreshToken,
      );
    }
  }

  @override
  Future<void> clearTokens() async {
    await Future.wait<void>([
      secureStorage.delete(key: StorageKeys.accessTokenKey),
      secureStorage.delete(key: StorageKeys.refreshTokenKey),
    ]);
  }
}
