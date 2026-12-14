import 'dart:async';

import 'package:flutter/foundation.dart';

/// Manages resend cooldown and post-success redirect countdown [Timer]s for
/// OTP verification and password-reset auth screens.
class AuthCountdownController extends ChangeNotifier {
  Timer? _redirectTimer;
  Timer? _cooldownTimer;

  int _redirectSeconds = 5;
  int _cooldownSeconds = 0;

  int get redirectSeconds => _redirectSeconds;
  int get cooldownSeconds => _cooldownSeconds;

  void startRedirectCountdown({
    int initialSeconds = 5,
    required VoidCallback onExpired,
  }) {
    if (_redirectTimer != null) return;
    _redirectSeconds = initialSeconds;
    notifyListeners();

    _redirectTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _redirectSeconds--;
      notifyListeners();
      if (_redirectSeconds <= 0) {
        timer.cancel();
        _redirectTimer = null;
        onExpired();
      }
    });
  }

  void cancelRedirectCountdown() {
    _redirectTimer?.cancel();
    _redirectTimer = null;
  }

  void startResendCooldown(int seconds) {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    if (seconds <= 0) {
      if (_cooldownSeconds != 0) {
        _cooldownSeconds = 0;
        notifyListeners();
      }
      return;
    }

    _cooldownSeconds = seconds;
    notifyListeners();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        _cooldownTimer = null;
        _cooldownSeconds = 0;
      } else {
        _cooldownSeconds--;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _redirectTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }
}
