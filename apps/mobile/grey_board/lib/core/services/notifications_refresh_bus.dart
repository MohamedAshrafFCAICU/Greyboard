import 'dart:async';

/// Lightweight broadcast signal asking active listeners to quietly refresh
/// unread notifications and active system banners without cross-feature imports.
class NotificationsRefreshBus {
  NotificationsRefreshBus({
    DateTime Function()? nowUtc,
    this.defaultMinInterval = const Duration(seconds: 5),
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  final DateTime Function() _nowUtc;
  final Duration defaultMinInterval;
  final StreamController<void> _controller = StreamController<void>.broadcast();
  DateTime? _lastEmittedUtc;

  Stream<void> get stream => _controller.stream;

  void requestRefresh({Duration? minInterval}) {
    if (_controller.isClosed) return;
    final now = _nowUtc();
    final throttle = minInterval ?? defaultMinInterval;
    if (_lastEmittedUtc != null &&
        now.difference(_lastEmittedUtc!) < throttle) {
      return;
    }
    _lastEmittedUtc = now;
    _controller.add(null);
  }

  void resetThrottle() => _lastEmittedUtc = null;

  void dispose() => _controller.close();
}
