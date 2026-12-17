import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../auth/i_token_storage.dart';
import '../constants/storage_keys.dart';
import 'i_notification_service.dart';
import 'storage_service.dart';
import 'window_security_service.dart';

/// Orchestrates multi-user session lifecycle transitions and clean cache boundary resets.
class SessionManager {
  final StorageService storageService;
  final ITokenStorage tokenStorage;
  final FlutterSecureStorage? secureStorage;
  final INotificationService? notificationService;
  final WindowSecurityService? windowSecurityService;
  final Future<void> Function()? onBeforeRemoteLogout;
  final Future<void> Function(String refreshToken)? onRemoteLogout;
  final Future<void> Function()? onClearHomeWidget;
  final Future<Directory> Function() _tempDirectoryProvider;
  final Future<Directory> Function() _supportDirectoryProvider;

  final Set<VoidCallback> _hydrationResetCallbacks = {};
  final Set<Future<void> Function()> _sessionDisconnectCallbacks = {};

  SessionManager({
    required this.storageService,
    required this.tokenStorage,
    this.secureStorage,
    this.notificationService,
    this.windowSecurityService,
    this.onBeforeRemoteLogout,
    this.onRemoteLogout,
    this.onClearHomeWidget,
    Future<Directory> Function()? tempDirectoryProvider,
    Future<Directory> Function()? supportDirectoryProvider,
  }) : _tempDirectoryProvider = tempDirectoryProvider ?? getTemporaryDirectory,
       _supportDirectoryProvider =
           supportDirectoryProvider ?? getApplicationSupportDirectory;

  /// Registers a repository hydration reset callback invoked during session switching.
  void registerHydrationReset(VoidCallback callback) {
    _hydrationResetCallbacks.add(callback);
  }

  /// Unregisters a previously registered hydration reset callback.
  void unregisterHydrationReset(VoidCallback callback) {
    _hydrationResetCallbacks.remove(callback);
  }

  /// Registers an async disconnect hook (e.g. pausing auto-refresh) invoked before
  /// switching or wiping user boxes.
  void registerDisconnectCallback(Future<void> Function() callback) {
    _sessionDisconnectCallbacks.add(callback);
  }

  /// Unregisters a previously registered disconnect hook.
  void unregisterDisconnectCallback(Future<void> Function() callback) {
    _sessionDisconnectCallbacks.remove(callback);
  }

  /// Executes strict Disk-First session switching protocol.
  Future<void> switchUserSession(String newUserId) async {
    // 1. Invoke registered disconnect / pause hooks
    for (final callback in _sessionDisconnectCallbacks) {
      try {
        await callback();
      } catch (e) {
        debugPrint('Error invoking session disconnect callback: $e');
      }
    }

    // 2. Cancel scheduled local notifications & clear window security flags
    try {
      await notificationService?.cancelAll();
    } catch (_) {}
    try {
      await windowSecurityService?.clearAll();
    } catch (_) {}

    // 3. Disk-First Ordering: close previous boxes (WITHOUT .clear()) and open new boxes
    await storageService.switchUser(newUserId);

    // 4. Reset in-memory hydration flags across all registered repositories
    for (final callback in _hydrationResetCallbacks) {
      try {
        callback();
      } catch (e) {
        debugPrint('Error invoking hydration reset callback: $e');
      }
    }
  }

  /// Executes Greyboard's mandatory Wipe-on-Logout / Session Revocation protocol:
  /// 1. Best-effort remote `POST /api/auth/logout` with `{ refreshToken }`.
  /// 2. Clear OS Home Widget state (`widget_is_authenticated: false`).
  /// 3. Cancel local notifications and run disconnect/pause hooks.
  /// 4. Delete all user-scoped Hive boxes and `greyboard_previews/<userId>/` from disk.
  /// 5. Clear tokens from [ITokenStorage] and reset Rule 10 hydration flags.
  Future<void> logoutAndWipe({String? userIdOverride}) async {
    final targetUserId = userIdOverride ?? storageService.activeUserId;

    // 1a. Best-effort pre-logout cleanup (e.g. FCM token unregister) while JWT is still valid
    if (onBeforeRemoteLogout != null) {
      try {
        await onBeforeRemoteLogout!();
      } catch (_) {
        // Offline or already-revoked sessions must still complete local wipe.
      }
    }

    // 1b. Best-effort remote logout
    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken != null &&
          refreshToken.trim().isNotEmpty &&
          onRemoteLogout != null) {
        await onRemoteLogout!(refreshToken.trim());
      }
    } catch (_) {
      // Offline or already-revoked sessions must still complete local wipe.
    }

    // 2. Clear OS Home Widget auth/data (fail-closed)
    try {
      await onClearHomeWidget?.call();
    } catch (_) {}

    // 3. Cancel local notifications, clear FLAG_SECURE & pause foreground services
    try {
      await notificationService?.cancelAll();
    } catch (_) {}
    try {
      await windowSecurityService?.clearAll();
    } catch (_) {}
    for (final callback in _sessionDisconnectCallbacks) {
      try {
        await callback();
      } catch (e) {
        debugPrint('Error invoking session disconnect callback: $e');
      }
    }

    // 4. Delete user-scoped Hive boxes, temporary previews, staged uploads, encrypted vault & per-user vault key
    if (targetUserId.trim().isNotEmpty) {
      await storageService.deleteUserBoxes(targetUserId);
      await _deleteUserPreviewDirectory(targetUserId);
      await _deleteUserVaultDirectory(targetUserId);
      await _deleteUserVaultKey(targetUserId);
    } else {
      await storageService.closeUserBoxes();
    }
    await _deleteUploadStageDirectory();
    await _deleteQuizProctoringDirectory();

    // 5. Clear stored tokens, reset Rule 10 hydration flags & clear image cache
    await tokenStorage.clearTokens();
    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    } catch (_) {
      // Safe no-op in pure-Dart unit tests without a Flutter binding.
    }
    for (final callback in _hydrationResetCallbacks) {
      try {
        callback();
      } catch (e) {
        debugPrint('Error invoking hydration reset callback: $e');
      }
    }
  }

  Future<void> _deleteUserPreviewDirectory(String userId) async {
    await _deleteUserDirectory(
      userId: userId,
      rootProvider: _tempDirectoryProvider,
      folderName: 'greyboard_previews',
    );
  }

  Future<void> _deleteUserVaultDirectory(String userId) async {
    await _deleteUserDirectory(
      userId: userId,
      rootProvider: _supportDirectoryProvider,
      folderName: 'greyboard_vault',
    );
  }

  Future<void> _deleteUserVaultKey(String userId) async {
    final storage = secureStorage;
    final sanitized = StorageService.sanitizeUserId(userId);
    if (storage == null || sanitized.isEmpty) return;
    try {
      await storage.delete(key: StorageKeys.offlineVaultMasterKey(sanitized));
    } catch (_) {}
  }

  Future<void> _deleteUploadStageDirectory() =>
      _deleteTempSubDirectory('greyboard_upload_stage');

  Future<void> _deleteQuizProctoringDirectory() =>
      _deleteTempSubDirectory('greyboard_quiz_proctoring');

  Future<void> _deleteTempSubDirectory(String folderName) async {
    try {
      final rootDir = await _tempDirectoryProvider();
      final separator = Platform.pathSeparator;
      final dir = Directory('${rootDir.path}$separator$folderName');
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  Future<void> _deleteUserDirectory({
    required String userId,
    required Future<Directory> Function() rootProvider,
    required String folderName,
  }) async {
    final sanitized = StorageService.sanitizeUserId(userId);
    if (sanitized.isEmpty) return;
    try {
      final rootDir = await rootProvider();
      final separator = Platform.pathSeparator;
      final targetDir = Directory(
        '${rootDir.path}$separator$folderName$separator$sanitized',
      );
      if (await targetDir.exists()) {
        await targetDir.delete(recursive: true);
      }
    } catch (_) {
      // Safe no-op in tests without path_provider or if directory is absent.
    }
  }
}
