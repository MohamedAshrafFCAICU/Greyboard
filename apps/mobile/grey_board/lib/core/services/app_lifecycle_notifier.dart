import 'package:flutter/widgets.dart';

/// Lightweight root-forwarded app lifecycle notifier.
///
/// Only the single root `WidgetsBindingObserver` in `lib/app.dart` calls
/// [handleLifecycleState]; feature widgets (e.g., media players or timers)
/// listen to [stateNotifier] or [isBackgrounded] and never register duplicate
/// `WidgetsBindingObserver`s.
class AppLifecycleNotifier {
  final ValueNotifier<AppLifecycleState> _stateNotifier =
      ValueNotifier<AppLifecycleState>(AppLifecycleState.resumed);

  ValueNotifier<AppLifecycleState> get stateNotifier => _stateNotifier;

  AppLifecycleState get currentState => _stateNotifier.value;

  bool get isBackgrounded =>
      _stateNotifier.value == AppLifecycleState.paused ||
      _stateNotifier.value == AppLifecycleState.inactive ||
      _stateNotifier.value == AppLifecycleState.hidden ||
      _stateNotifier.value == AppLifecycleState.detached;

  void handleLifecycleState(AppLifecycleState state) {
    if (_stateNotifier.value != state) {
      _stateNotifier.value = state;
    }
  }

  void dispose() {
    _stateNotifier.dispose();
  }
}
