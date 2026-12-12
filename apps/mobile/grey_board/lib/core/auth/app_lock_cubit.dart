import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/biometric_service.dart';
import '../services/storage_service.dart';
import 'app_lock_state.dart';

typedef ClockFn = DateTime Function();

/// Manages Biometric App Lock lifecycle, configurable background auto-lock
/// timeout (default 15s), and 500ms OS dialog grace window.
class AppLockCubit extends Cubit<AppLockState> {
  final IBiometricService biometricService;
  final StorageService storageService;
  final Duration lockTimeout;
  final ClockFn _now;

  DateTime? _pausedAt;
  DateTime? _lastAuthDismissedAt;

  AppLockCubit({
    required this.biometricService,
    required this.storageService,
    this.lockTimeout = const Duration(seconds: 15),
    ClockFn? clock,
  }) : _now = clock ?? DateTime.now,
       super(const AppLockState()) {
    initialize();
  }

  /// Initializes hardware capability and reads persistent user preference.
  Future<void> initialize() async {
    final isHardwareAvailable = await biometricService.isBiometricAvailable();
    final isEnabled =
        storageService.isBiometricLockEnabled() && isHardwareAvailable;

    emit(
      state.copyWith(
        isHardwareAvailable: isHardwareAvailable,
        isEnabled: isEnabled,
        // If biometric lock is enabled, start app in locked state
        isLocked: isEnabled,
      ),
    );
  }

  /// Handles [AppLifecycleState] transitions forwarded from the root observer.
  void handleLifecycleState(AppLifecycleState lifecycleState) {
    if (!state.isEnabled) return;

    if (lifecycleState == AppLifecycleState.paused ||
        lifecycleState == AppLifecycleState.hidden) {
      // If an OS biometric prompt is currently active, ignore this backgrounding event
      if (state.isAuthenticating) return;
      _pausedAt = _now();
    } else if (lifecycleState == AppLifecycleState.resumed) {
      // 500ms grace window: ignore focus return caused by OS prompt dismissal
      if (_lastAuthDismissedAt != null) {
        final elapsedSinceDismiss = _now().difference(_lastAuthDismissedAt!);
        if (elapsedSinceDismiss < const Duration(milliseconds: 500)) {
          _pausedAt = null;
          return;
        }
      }

      // Background auto-lock threshold
      if (_pausedAt != null) {
        final elapsed = _now().difference(_pausedAt!);
        if (elapsed >= lockTimeout) {
          emit(state.copyWith(isLocked: true));
        }
        _pausedAt = null;
      }
    }
  }

  /// Prompts biometric / device PIN authentication to unlock the app.
  Future<bool> authenticateAndUnlock({required String localizedReason}) async {
    if (state.isAuthenticating) return false;

    emit(state.copyWith(isAuthenticating: true, errorMessage: null));
    try {
      final success = await biometricService.authenticate(
        localizedReason: localizedReason,
      );
      _lastAuthDismissedAt = _now();
      if (success) {
        emit(
          state.copyWith(
            isLocked: false,
            isAuthenticating: false,
            errorMessage: null,
          ),
        );
        return true;
      } else {
        emit(state.copyWith(isAuthenticating: false, errorMessage: null));
        return false;
      }
    } catch (e) {
      _lastAuthDismissedAt = _now();
      emit(state.copyWith(isAuthenticating: false, errorMessage: e.toString()));
      return false;
    }
  }

  /// Toggles biometric lock preference from Settings / Profile.
  /// Verifies biometrics before toggling to ensure authorized change.
  Future<bool> setBiometricEnabled(
    bool enabled, {
    required String localizedReason,
  }) async {
    if (!state.isHardwareAvailable) return false;

    emit(state.copyWith(isAuthenticating: true, errorMessage: null));
    try {
      final authenticated = await biometricService.authenticate(
        localizedReason: localizedReason,
      );
      _lastAuthDismissedAt = _now();
      if (authenticated) {
        await storageService.setBiometricLockEnabled(enabled);
        emit(
          state.copyWith(
            isEnabled: enabled,
            isLocked: false,
            isAuthenticating: false,
            errorMessage: null,
          ),
        );
        return true;
      } else {
        emit(state.copyWith(isAuthenticating: false));
        return false;
      }
    } catch (e) {
      _lastAuthDismissedAt = _now();
      emit(state.copyWith(isAuthenticating: false, errorMessage: e.toString()));
      return false;
    }
  }

  /// Manually locks the app (e.g. from security quick actions).
  void manualLock() {
    if (state.isEnabled) {
      emit(state.copyWith(isLocked: true));
    }
  }

  /// Manually unlocks the app (e.g. after password re-verification or logout).
  void manualUnlock() {
    emit(state.copyWith(isLocked: false));
  }
}
