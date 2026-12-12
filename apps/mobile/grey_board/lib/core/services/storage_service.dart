import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:uuid/uuid.dart';

import '../constants/storage_keys.dart';
import '../sync/async_lock.dart';
import '../utils/logger.dart';

/// Centralized, multi-user storage engine managing AES-256 encrypted Hive CE
/// `Box<String>` instances.
///
/// Features:
/// - Strictly `Box<String>` JSON storage (zero `@HiveType` adapters).
/// - AES-256 [HiveAesCipher] encryption enabled by default (key stored in
///   [FlutterSecureStorage]) with automatic corrupt/unencrypted box recovery
///   (critical alongside Android `resetOnError: true`) and a test-mode bypass.
/// - Serialized box lifecycle via [AsyncLock] (`_lifecycleLock`).
/// - Generic user-scoped box registry (`registerUserBox` / `getUserBox`) with
///   mandatory Wipe-on-Logout (`deleteUserBoxes`).
class StorageService {
  static final StorageService _instance = StorageService._internal();

  factory StorageService({FlutterSecureStorage? secureStorage}) {
    if (secureStorage != null) {
      _instance._secureStorage = secureStorage;
    }
    return _instance;
  }

  StorageService._internal();

  FlutterSecureStorage? _secureStorage;
  bool _cachedBiometricEnabled = false;

  // Encryption state
  HiveCipher? _encryptionCipher;
  bool _resetPreExistingBoxes = false;
  final Set<String> _verifiedEncryptedBoxes = {};

  HiveCipher? get encryptionCipher => _encryptionCipher;

  // Concurrency lock for box open/close/switch/wipe operations
  final AsyncLock _lifecycleLock = AsyncLock();

  // Global Device Boxes
  Box<String>? _appPrefsBox;
  Box<String>? _userProfileBox;

  // Generic Feature Box Registry (baseName -> open Box<String> for active user)
  final Set<String> _registeredUserBoxNames = <String>{};
  final Map<String, Box<String>> _openUserBoxes = <String, Box<String>>{};

  String? _activeUserId;
  String get activeUserId => _activeUserId ?? '';

  bool get isUserContextActive =>
      _activeUserId != null && _activeUserId!.isNotEmpty;

  // ---------------------------------------------------------------------------
  // Global Box Getters
  // ---------------------------------------------------------------------------
  Box<String> get appPrefsBox => _appPrefsBox!;
  Box<String> get settingsBox => _appPrefsBox!;
  Box<String> get userProfileBox => _userProfileBox!;

  // ---------------------------------------------------------------------------
  // Generic User-Scoped Box Registry
  // ---------------------------------------------------------------------------

  /// Registers a feature-owned user-scoped box [baseName] so it is opened
  /// automatically on [openUserBoxes] / [switchUser] and closed on [closeUserBoxes].
  void registerUserBox(String baseName) {
    final trimmed = baseName.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _registeredUserBoxNames.add(trimmed);
  }

  /// Returns an open registered user-scoped box by [baseName], or `null` if
  /// not registered or not currently open.
  Box<String>? getUserBox(String baseName) {
    final box = _openUserBoxes[baseName];
    return (box != null && box.isOpen) ? box : null;
  }

  /// Watches a registered user-scoped box by [baseName].
  Stream<BoxEvent> watchUserBox(String baseName, {dynamic key}) =>
      getUserBox(baseName)?.watch(key: key) ?? const Stream.empty();

  /// Checks whether a domain box has been marked hydrated for the active user.
  bool isBoxHydrated(String domain) {
    final box = _appPrefsBox;
    if (box == null || !box.isOpen) return false;
    return box.get(
          '${StorageKeys.metaPrefix}hydrated_${activeUserId}_$domain',
        ) ==
        'true';
  }

  /// Marks whether a domain box has been hydrated for the active user.
  Future<void> setBoxHydrated(String domain, [bool hydrated = true]) async {
    final box = _appPrefsBox;
    if (box == null || !box.isOpen) return;
    await box.put(
      '${StorageKeys.metaPrefix}hydrated_${activeUserId}_$domain',
      hydrated ? 'true' : 'false',
    );
  }

  // ---------------------------------------------------------------------------
  // User ID Sanitization
  // ---------------------------------------------------------------------------
  static String sanitizeUserId(String? userId) {
    if (userId == null || userId.trim().isEmpty) {
      return '';
    }
    return userId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  }

  // ---------------------------------------------------------------------------
  // AES-256 Encryption & Recovery
  // ---------------------------------------------------------------------------

  /// Initializes or loads the 256-bit AES encryption key from [secureStorage].
  ///
  /// When a brand-new key is generated (fresh install or after Android Keystore
  /// `resetOnError`), any pre-existing unencrypted or key-mismatched Hive boxes
  /// on disk are safely reset before opening.
  ///
  /// Set [bypassEncryptionForTest] to `true` in unit tests that do not need
  /// cipher overhead.
  Future<void> initEncryption(
    FlutterSecureStorage secureStorage, {
    bool bypassEncryptionForTest = false,
  }) async {
    _secureStorage = secureStorage;
    if (bypassEncryptionForTest) {
      _encryptionCipher = null;
      _resetPreExistingBoxes = false;
      _verifiedEncryptedBoxes.clear();
      return;
    }

    List<int>? keyBytes;
    var generatedNewKey = false;

    String? existingEncoded;
    try {
      existingEncoded = await secureStorage.read(
        key: StorageKeys.hiveEncryptionKey,
      );
    } catch (_) {
      existingEncoded = null;
    }

    if (existingEncoded != null && existingEncoded.isNotEmpty) {
      try {
        final decoded = base64Url.decode(existingEncoded);
        if (decoded.length == 32) {
          keyBytes = decoded;
        }
      } catch (_) {
        keyBytes = null;
      }
    }

    if (keyBytes == null) {
      keyBytes = Hive.generateSecureKey();
      try {
        await secureStorage.write(
          key: StorageKeys.hiveEncryptionKey,
          value: base64UrlEncode(keyBytes),
        );
      } catch (e) {
        AppLogger.warning(
          '[StorageService] Failed to persist Hive encryption key: '
          '${AppLogger.describeError(e)}',
        );
      }
      generatedNewKey = true;
    }

    _encryptionCipher = HiveAesCipher(keyBytes);
    _resetPreExistingBoxes = generatedNewKey;
    _verifiedEncryptedBoxes.clear();
  }

  /// Opens a Hive CE box using the configured [encryptionCipher], catching and
  /// recreating any corrupt or key-mismatched box on disk so the app never
  /// crashes on startup after an OS Keystore reset.
  Future<Box<String>> openEncryptedBox(String name) async {
    final cipher = _encryptionCipher;
    if (cipher != null &&
        _resetPreExistingBoxes &&
        !_verifiedEncryptedBoxes.contains(name)) {
      try {
        if (await Hive.boxExists(name)) {
          if (Hive.isBoxOpen(name)) {
            await Hive.box<String>(name).close();
          }
          await Hive.deleteBoxFromDisk(name);
        }
      } catch (e) {
        AppLogger.warning(
          '[StorageService] Error resetting pre-existing box "$name": '
          '${AppLogger.describeError(e)}',
        );
      }
    }

    try {
      final box = await Hive.openBox<String>(name, encryptionCipher: cipher);
      if (cipher != null) {
        _verifiedEncryptedBoxes.add(name);
      }
      return box;
    } catch (e) {
      AppLogger.warning(
        '[StorageService] Resetting corrupt/key-mismatched box "$name": '
        '${AppLogger.describeError(e)}',
      );
      try {
        if (Hive.isBoxOpen(name)) {
          await Hive.box<String>(name).close();
        }
      } catch (_) {}
      await Hive.deleteBoxFromDisk(name);
      final box = await Hive.openBox<String>(name, encryptionCipher: cipher);
      if (cipher != null) {
        _verifiedEncryptedBoxes.add(name);
      }
      return box;
    }
  }

  // ---------------------------------------------------------------------------
  // Lifecycle & Multi-User Isolation
  // ---------------------------------------------------------------------------

  /// Opens global device boxes (`app_prefs_box`, `user_profile_box`).
  Future<void> initGlobal({
    String? subDir,
    HiveCipher? encryptionCipher,
    bool skipInitFlutter = false,
  }) {
    return _lifecycleLock.synchronized(() async {
      if (encryptionCipher != null) {
        _encryptionCipher = encryptionCipher;
      }
      if (!skipInitFlutter) {
        try {
          await Hive.initFlutter(subDir);
        } catch (_) {
          // In unit tests where Hive.init(tempDir) is pre-configured.
        }
      }

      _appPrefsBox = await openEncryptedBox(StorageKeys.appPrefsBox);
      _userProfileBox = await openEncryptedBox(StorageKeys.userProfileBox);
      await _ensureDeviceId();
      await _hydrateBiometricPreference();
    });
  }

  Future<void> _hydrateBiometricPreference() async {
    try {
      if (_secureStorage != null) {
        final secVal = await _secureStorage!.read(
          key: StorageKeys.biometricLockEnabledKey,
        );
        if (secVal != null) {
          _cachedBiometricEnabled = secVal == 'true';
        } else if (_appPrefsBox != null &&
            _appPrefsBox!.containsKey(StorageKeys.biometricLockEnabledKey)) {
          final hiveVal = _appPrefsBox!.get(
            StorageKeys.biometricLockEnabledKey,
          );
          _cachedBiometricEnabled = hiveVal == 'true';
          await _secureStorage!.write(
            key: StorageKeys.biometricLockEnabledKey,
            value: hiveVal ?? 'false',
          );
          await _appPrefsBox!.delete(StorageKeys.biometricLockEnabledKey);
        }
      } else {
        _cachedBiometricEnabled =
            _appPrefsBox?.get(StorageKeys.biometricLockEnabledKey) == 'true';
      }
    } catch (e) {
      AppLogger.warning(
        '[StorageService] Biometric preference read warning: '
        '${AppLogger.describeError(e)}',
      );
      _cachedBiometricEnabled =
          _appPrefsBox?.get(StorageKeys.biometricLockEnabledKey) == 'true';
    }
  }

  bool _areUserBoxesOpenFor(String sanitizedUserId) {
    if (sanitizedUserId.isEmpty || _activeUserId != sanitizedUserId) {
      return false;
    }
    for (final baseName in _registeredUserBoxNames) {
      final box = _openUserBoxes[baseName];
      if (box == null || !box.isOpen) return false;
    }
    return true;
  }

  /// Opens all user-scoped boxes for authenticated [userId].
  Future<void> openUserBoxes(String userId) {
    return _lifecycleLock.synchronized(() => _openUserBoxesUnlocked(userId));
  }

  Future<void> _openUserBoxesUnlocked(String userId) async {
    final sanitized = sanitizeUserId(userId);
    if (sanitized.isEmpty) {
      throw ArgumentError.value(
        userId,
        'userId',
        'Cannot open user boxes for an empty userId (Guest Mode is disabled).',
      );
    }
    if (_areUserBoxesOpenFor(sanitized)) return;

    if (_activeUserId != null) {
      await _closeUserBoxesUnlocked();
    }

    for (final baseName in _registeredUserBoxNames) {
      _openUserBoxes[baseName] = await openEncryptedBox(
        '${baseName}_$sanitized',
      );
    }

    _activeUserId = sanitized;
  }

  /// Closes active user-scoped boxes while preserving their data on disk
  /// (Disk-First: NEVER calls `.clear()`).
  Future<void> closeUserBoxes() {
    return _lifecycleLock.synchronized(_closeUserBoxesUnlocked);
  }

  Future<void> _closeUserBoxesUnlocked() async {
    _activeUserId = null;
    for (final box in _openUserBoxes.values) {
      if (box.isOpen) {
        try {
          await box.close();
        } catch (e) {
          AppLogger.warning(
            '[StorageService] Error closing box "${box.name}": '
            '${AppLogger.describeError(e)}',
          );
        }
      }
    }
    _openUserBoxes.clear();
  }

  /// Non-destructive user switching: closes previous boxes and opens [newUserId].
  Future<void> switchUser(String newUserId) {
    return _lifecycleLock.synchronized(() async {
      final sanitized = sanitizeUserId(newUserId);
      if (sanitized.isEmpty) {
        throw ArgumentError.value(
          newUserId,
          'newUserId',
          'Cannot switch to an empty userId (Guest Mode is disabled).',
        );
      }
      if (_areUserBoxesOpenFor(sanitized)) return;
      await _closeUserBoxesUnlocked();
      await _openUserBoxesUnlocked(sanitized);
    });
  }

  /// Deletes all user-scoped Hive boxes and hydration flags for [userId] from disk
  /// (mandatory Wipe-on-Logout / Session Revocation).
  Future<void> deleteUserBoxes(String userId) {
    return _lifecycleLock.synchronized(() async {
      final sanitized = sanitizeUserId(userId);
      if (sanitized.isEmpty) return;

      if (_activeUserId == sanitized) {
        await _closeUserBoxesUnlocked();
      }

      for (final baseName in _registeredUserBoxNames) {
        final boxName = '${baseName}_$sanitized';
        try {
          if (Hive.isBoxOpen(boxName)) {
            await Hive.box<String>(boxName).close();
          }
          if (await Hive.boxExists(boxName)) {
            await Hive.deleteBoxFromDisk(boxName);
          }
          _verifiedEncryptedBoxes.remove(boxName);
        } catch (e) {
          AppLogger.warning(
            '[StorageService] Failed deleting box "$boxName": '
            '${AppLogger.describeError(e)}',
          );
        }
      }

      if (_appPrefsBox != null && _appPrefsBox!.isOpen) {
        final hydrationPrefix =
            '${StorageKeys.metaPrefix}hydrated_${sanitized}_';
        final keysToDelete = _appPrefsBox!.keys
            .where((k) => k.toString().startsWith(hydrationPrefix))
            .toList(growable: false);
        if (keysToDelete.isNotEmpty) {
          await _appPrefsBox!.deleteAll(keysToDelete);
        }
      }
    });
  }

  /// Resets in-memory state for tests after `Hive.close()`.
  @visibleForTesting
  void resetForTest() {
    _appPrefsBox = null;
    _userProfileBox = null;
    _openUserBoxes.clear();
    _registeredUserBoxNames.clear();
    _activeUserId = null;
    _encryptionCipher = null;
    _resetPreExistingBoxes = false;
    _verifiedEncryptedBoxes.clear();
    _cachedBiometricEnabled = false;
  }

  // ---------------------------------------------------------------------------
  // Preference Helpers
  // ---------------------------------------------------------------------------
  String? getTheme() => _appPrefsBox?.get(StorageKeys.themeModeKey);

  Future<void> saveTheme(String theme) async {
    await _appPrefsBox?.put(StorageKeys.themeModeKey, theme);
  }

  String? getSavedLocale() => _appPrefsBox?.get(StorageKeys.languageCodeKey);

  String getLanguage() {
    final lang = _appPrefsBox?.get(StorageKeys.languageCodeKey);
    return (lang != null && lang.trim().isNotEmpty) ? lang.trim() : 'en';
  }

  Future<void> saveLanguage(String lang) async {
    await _appPrefsBox?.put(StorageKeys.languageCodeKey, lang);
  }

  Future<void> saveLocale(String localeCode) => saveLanguage(localeCode);

  bool isOnboardingCompleted() =>
      _appPrefsBox?.get(StorageKeys.onboardingCompletedKey) == 'true';

  Future<void> setOnboardingCompleted(bool completed) async {
    await _appPrefsBox?.put(
      StorageKeys.onboardingCompletedKey,
      completed ? 'true' : 'false',
    );
  }

  bool isBiometricLockEnabled() => _cachedBiometricEnabled;

  Future<void> setBiometricLockEnabled(bool enabled) async {
    _cachedBiometricEnabled = enabled;
    try {
      if (_secureStorage != null) {
        await _secureStorage!.write(
          key: StorageKeys.biometricLockEnabledKey,
          value: enabled ? 'true' : 'false',
        );
      } else {
        await _appPrefsBox?.put(
          StorageKeys.biometricLockEnabledKey,
          enabled ? 'true' : 'false',
        );
      }
      if (_secureStorage != null &&
          _appPrefsBox != null &&
          _appPrefsBox!.containsKey(StorageKeys.biometricLockEnabledKey)) {
        await _appPrefsBox!.delete(StorageKeys.biometricLockEnabledKey);
      }
    } catch (e) {
      AppLogger.warning(
        '[StorageService] Failed saving biometric preference: '
        '${AppLogger.describeError(e)}',
      );
    }
  }

  bool areNotificationsEnabled() =>
      _appPrefsBox?.get(StorageKeys.notificationsEnabledKey) != 'false';

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _appPrefsBox?.put(
      StorageKeys.notificationsEnabledKey,
      enabled ? 'true' : 'false',
    );
  }

  bool hasPromptedNotificationPermission() =>
      _appPrefsBox?.get(StorageKeys.notificationPermissionPromptedKey) ==
      'true';

  Future<void> setNotificationPermissionPrompted(bool prompted) async {
    await _appPrefsBox?.put(
      StorageKeys.notificationPermissionPromptedKey,
      prompted ? 'true' : 'false',
    );
  }

  Map<String, String>? getFcmRegisteredMeta() {
    final raw = _appPrefsBox?.get(StorageKeys.fcmRegisteredTokenMetaKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final token = decoded['token']?.toString().trim() ?? '';
      final userId = decoded['userId']?.toString().trim() ?? '';
      final language = decoded['language']?.toString().trim() ?? '';
      if (token.isEmpty || userId.isEmpty || language.isEmpty) return null;
      return <String, String>{
        'token': token,
        'userId': userId,
        'language': language,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> saveFcmRegisteredMeta({
    required String token,
    required String userId,
    required String language,
  }) async {
    final encoded = jsonEncode(<String, String>{
      'token': token.trim(),
      'userId': userId.trim(),
      'language': language.trim().toLowerCase(),
    });
    await _appPrefsBox?.put(StorageKeys.fcmRegisteredTokenMetaKey, encoded);
  }

  Future<void> clearFcmRegisteredMeta() async {
    await _appPrefsBox?.delete(StorageKeys.fcmRegisteredTokenMetaKey);
  }

  List<String> getDrawerFavorites(String userId) {
    final sanitized = sanitizeUserId(userId);
    final raw = _appPrefsBox?.get(
      '${StorageKeys.drawerFavoritesKeyPrefix}$sanitized',
    );
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList(growable: false);
      }
    } catch (_) {}
    return const [];
  }

  Future<void> saveDrawerFavorites(String userId, List<String> routes) async {
    final sanitized = sanitizeUserId(userId);
    await _appPrefsBox?.put(
      '${StorageKeys.drawerFavoritesKeyPrefix}$sanitized',
      jsonEncode(routes),
    );
  }

  Future<void> saveSetting(String key, String value) async {
    await _appPrefsBox?.put(key, value);
  }

  String? getSetting(String key) => _appPrefsBox?.get(key);

  Future<void> _ensureDeviceId() async {
    final existing = _appPrefsBox?.get(StorageKeys.deviceIdKey);
    if (existing == null || existing.trim().isEmpty) {
      await _appPrefsBox?.put(StorageKeys.deviceIdKey, const Uuid().v4());
    }
  }

  String? getDeviceId() {
    final existing = _appPrefsBox?.get(StorageKeys.deviceIdKey);
    if (existing != null && existing.trim().isNotEmpty) {
      return existing;
    }
    if (_appPrefsBox != null && _appPrefsBox!.isOpen) {
      final generated = const Uuid().v4();
      _appPrefsBox!.put(StorageKeys.deviceIdKey, generated);
      return generated;
    }
    return null;
  }
}
