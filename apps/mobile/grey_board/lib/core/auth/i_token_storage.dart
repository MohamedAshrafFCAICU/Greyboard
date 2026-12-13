import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/storage_keys.dart';

/// Persisted session snapshot read locally at cold boot (0ms, zero network).
class StoredSessionSnapshot {
  final String accessToken;
  final String refreshToken;
  final String userId;
  final String userFullName;
  final String email;
  final String role;
  final DateTime? expiresAt;
  final bool rememberMe;
  final bool needsProfileCompletion;

  const StoredSessionSnapshot({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.userFullName,
    required this.email,
    required this.role,
    this.expiresAt,
    required this.rememberMe,
    required this.needsProfileCompletion,
  });
}

/// Decoupled token & session-metadata persistence contract used by
/// `core/network`, `SessionManager`, and `features/auth`.
abstract class ITokenStorage {
  Future<String?> getAccessToken();

  Future<String?> getRefreshToken();

  Future<String?> getUserId();

  Future<String?> getUserFullName();

  Future<String?> getUserEmail();

  Future<String?> getUserRole();

  Future<bool> isRememberedSession();

  Future<bool> getNeedsProfileCompletion();

  Future<String?> getPendingEphemeralUserId();

  Future<void> clearPendingEphemeralUserId();

  Future<StoredSessionSnapshot?> readSessionSnapshot();

  Future<void> saveTokens({required String accessToken, String? refreshToken});

  Future<void> updateUserSummary({
    required String fullName,
    required String email,
  });

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String userFullName,
    required String email,
    required String role,
    DateTime? expiresAt,
    required bool rememberMe,
    required bool needsProfileCompletion,
  });

  Future<void> setNeedsProfileCompletion(bool value);

  Future<void> clearTokens();
}

/// Default [ITokenStorage] backed by [FlutterSecureStorage] with strict
/// ephemeral (`rememberMe == false`) in-memory isolation so silent token
/// refreshes never leak unremembered tokens to disk.
class SecureTokenStorage implements ITokenStorage {
  final FlutterSecureStorage secureStorage;

  bool _isRemembered = true;
  String? _memAccessToken;
  String? _memRefreshToken;
  String? _memUserId;
  String? _memUserFullName;
  String? _memEmail;
  String? _memRole;
  String? _memExpiresAtIso;
  bool _memNeedsProfileCompletion = false;

  SecureTokenStorage({required this.secureStorage});

  @override
  Future<String?> getAccessToken() async {
    if (!_isRemembered) return _memAccessToken;
    return secureStorage.read(key: StorageKeys.accessTokenKey);
  }

  @override
  Future<String?> getRefreshToken() async {
    if (!_isRemembered) return _memRefreshToken;
    return secureStorage.read(key: StorageKeys.refreshTokenKey);
  }

  @override
  Future<String?> getUserId() async {
    if (!_isRemembered) return _memUserId;
    return secureStorage.read(key: StorageKeys.userIdKey);
  }

  @override
  Future<String?> getUserFullName() async {
    if (!_isRemembered) return _memUserFullName;
    return secureStorage.read(key: StorageKeys.userFullNameKey);
  }

  @override
  Future<String?> getUserEmail() async {
    if (!_isRemembered) return _memEmail;
    return secureStorage.read(key: StorageKeys.userEmailKey);
  }

  @override
  Future<String?> getUserRole() async {
    if (!_isRemembered) return _memRole;
    return secureStorage.read(key: StorageKeys.userRoleKey);
  }

  @override
  Future<bool> isRememberedSession() async {
    if (!_isRemembered) return false;
    final raw = await secureStorage.read(key: StorageKeys.rememberMeKey);
    return raw != 'false';
  }

  @override
  Future<bool> getNeedsProfileCompletion() async {
    if (!_isRemembered) return _memNeedsProfileCompletion;
    final raw = await secureStorage.read(
      key: StorageKeys.needsProfileCompletionKey,
    );
    return raw == 'true';
  }

  @override
  Future<String?> getPendingEphemeralUserId() {
    return secureStorage.read(key: StorageKeys.ephemeralUserIdKey);
  }

  @override
  Future<void> clearPendingEphemeralUserId() {
    return secureStorage.delete(key: StorageKeys.ephemeralUserIdKey);
  }

  @override
  Future<StoredSessionSnapshot?> readSessionSnapshot() async {
    if (!_isRemembered) {
      final refresh = _memRefreshToken?.trim();
      final userId = _memUserId?.trim();
      if (refresh == null ||
          refresh.isEmpty ||
          userId == null ||
          userId.isEmpty) {
        return null;
      }
      return StoredSessionSnapshot(
        accessToken: _memAccessToken ?? '',
        refreshToken: refresh,
        userId: userId,
        userFullName: _memUserFullName ?? '',
        email: _memEmail ?? '',
        role: _memRole ?? 'User',
        expiresAt: _memExpiresAtIso != null
            ? DateTime.tryParse(_memExpiresAtIso!)
            : null,
        rememberMe: false,
        needsProfileCompletion: _memNeedsProfileCompletion,
      );
    }

    final results = await Future.wait<String?>([
      secureStorage.read(key: StorageKeys.accessTokenKey),
      secureStorage.read(key: StorageKeys.refreshTokenKey),
      secureStorage.read(key: StorageKeys.userIdKey),
      secureStorage.read(key: StorageKeys.userFullNameKey),
      secureStorage.read(key: StorageKeys.userEmailKey),
      secureStorage.read(key: StorageKeys.userRoleKey),
      secureStorage.read(key: StorageKeys.expiresAtKey),
      secureStorage.read(key: StorageKeys.rememberMeKey),
      secureStorage.read(key: StorageKeys.needsProfileCompletionKey),
    ]);

    final access = results[0]?.trim() ?? '';
    final refresh = results[1]?.trim() ?? '';
    final userId = results[2]?.trim() ?? '';
    final rememberRaw = results[7];

    if (refresh.isEmpty || userId.isEmpty || rememberRaw == 'false') {
      return null;
    }

    return StoredSessionSnapshot(
      accessToken: access,
      refreshToken: refresh,
      userId: userId,
      userFullName: results[3]?.trim() ?? '',
      email: results[4]?.trim() ?? '',
      role: (results[5]?.trim().isNotEmpty ?? false)
          ? results[5]!.trim()
          : 'User',
      expiresAt: results[6] != null ? DateTime.tryParse(results[6]!) : null,
      rememberMe: true,
      needsProfileCompletion: results[8] == 'true',
    );
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    if (!_isRemembered) {
      _memAccessToken = accessToken;
      if (refreshToken != null && refreshToken.trim().isNotEmpty) {
        _memRefreshToken = refreshToken;
      }
      return;
    }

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
  Future<void> updateUserSummary({
    required String fullName,
    required String email,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();
    if (!_isRemembered) {
      if (trimmedName.isNotEmpty) _memUserFullName = trimmedName;
      if (trimmedEmail.isNotEmpty) _memEmail = trimmedEmail;
      return;
    }

    await Future.wait<void>([
      if (trimmedName.isNotEmpty)
        secureStorage.write(
          key: StorageKeys.userFullNameKey,
          value: trimmedName,
        ),
      if (trimmedEmail.isNotEmpty)
        secureStorage.write(key: StorageKeys.userEmailKey, value: trimmedEmail),
    ]);
  }

  @override
  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String userFullName,
    required String email,
    required String role,
    DateTime? expiresAt,
    required bool rememberMe,
    required bool needsProfileCompletion,
  }) async {
    _isRemembered = rememberMe;

    if (!rememberMe) {
      _memAccessToken = accessToken;
      _memRefreshToken = refreshToken;
      _memUserId = userId;
      _memUserFullName = userFullName;
      _memEmail = email;
      _memRole = role;
      _memExpiresAtIso = expiresAt?.toUtc().toIso8601String();
      _memNeedsProfileCompletion = needsProfileCompletion;

      await _deletePersistedSessionKeys();
      await secureStorage.write(
        key: StorageKeys.ephemeralUserIdKey,
        value: userId,
      );
      return;
    }

    _clearMemoryFields();
    await Future.wait<void>([
      secureStorage.delete(key: StorageKeys.ephemeralUserIdKey),
      secureStorage.write(key: StorageKeys.accessTokenKey, value: accessToken),
      secureStorage.write(
        key: StorageKeys.refreshTokenKey,
        value: refreshToken,
      ),
      secureStorage.write(key: StorageKeys.userIdKey, value: userId),
      secureStorage.write(
        key: StorageKeys.userFullNameKey,
        value: userFullName,
      ),
      secureStorage.write(key: StorageKeys.userEmailKey, value: email),
      secureStorage.write(key: StorageKeys.userRoleKey, value: role),
      secureStorage.write(key: StorageKeys.rememberMeKey, value: 'true'),
      secureStorage.write(
        key: StorageKeys.needsProfileCompletionKey,
        value: needsProfileCompletion ? 'true' : 'false',
      ),
      if (expiresAt != null)
        secureStorage.write(
          key: StorageKeys.expiresAtKey,
          value: expiresAt.toUtc().toIso8601String(),
        )
      else
        secureStorage.delete(key: StorageKeys.expiresAtKey),
    ]);
  }

  @override
  Future<void> setNeedsProfileCompletion(bool value) async {
    if (!_isRemembered) {
      _memNeedsProfileCompletion = value;
      return;
    }
    await secureStorage.write(
      key: StorageKeys.needsProfileCompletionKey,
      value: value ? 'true' : 'false',
    );
  }

  @override
  Future<void> clearTokens() async {
    _isRemembered = true;
    _clearMemoryFields();
    await Future.wait<void>([
      _deletePersistedSessionKeys(),
      secureStorage.delete(key: StorageKeys.ephemeralUserIdKey),
    ]);
  }

  void _clearMemoryFields() {
    _memAccessToken = null;
    _memRefreshToken = null;
    _memUserId = null;
    _memUserFullName = null;
    _memEmail = null;
    _memRole = null;
    _memExpiresAtIso = null;
    _memNeedsProfileCompletion = false;
  }

  Future<void> _deletePersistedSessionKeys() {
    return Future.wait<void>([
      secureStorage.delete(key: StorageKeys.accessTokenKey),
      secureStorage.delete(key: StorageKeys.refreshTokenKey),
      secureStorage.delete(key: StorageKeys.userIdKey),
      secureStorage.delete(key: StorageKeys.userFullNameKey),
      secureStorage.delete(key: StorageKeys.userEmailKey),
      secureStorage.delete(key: StorageKeys.userRoleKey),
      secureStorage.delete(key: StorageKeys.expiresAtKey),
      secureStorage.delete(key: StorageKeys.rememberMeKey),
      secureStorage.delete(key: StorageKeys.needsProfileCompletionKey),
    ]);
  }
}
