import 'dart:async';

enum AuthEventType { unauthorized }

enum UnauthorizedReason { sessionExpired, sessionCompromised, accountRevoked }

/// A simple event bus to broadcast authentication-related events (like 401 Unauthorized)
/// from the network layer to the presentation layer without direct coupling.
class AuthEventBus {
  final _controller = StreamController<AuthEventType>.broadcast();
  final _unauthorizedReasonController =
      StreamController<UnauthorizedReason>.broadcast();
  final _authResumedController = StreamController<void>.broadcast();
  int _sessionEpoch = 0;
  int? _unauthorizedFiredForEpoch;

  Stream<AuthEventType> get stream => _controller.stream;
  Stream<UnauthorizedReason> get onUnauthorized =>
      _unauthorizedReasonController.stream;
  Stream<void> get onAuthResumed => _authResumedController.stream;
  int get sessionEpoch => _sessionEpoch;

  int advanceSessionEpoch() {
    _sessionEpoch += 1;
    return _sessionEpoch;
  }

  void fireUnauthorized({
    int? expectedEpoch,
    UnauthorizedReason reason = UnauthorizedReason.sessionExpired,
  }) {
    if (_controller.isClosed) return;
    if (expectedEpoch != null && expectedEpoch != _sessionEpoch) {
      return;
    }
    if (_unauthorizedFiredForEpoch == _sessionEpoch) {
      return;
    }
    _unauthorizedFiredForEpoch = _sessionEpoch;
    _controller.add(AuthEventType.unauthorized);
    if (!_unauthorizedReasonController.isClosed) {
      _unauthorizedReasonController.add(reason);
    }
  }

  void fireAuthResumed() {
    if (_authResumedController.isClosed) return;
    _authResumedController.add(null);
  }

  void dispose() {
    if (!_controller.isClosed) {
      _controller.close();
    }
    if (!_unauthorizedReasonController.isClosed) {
      _unauthorizedReasonController.close();
    }
    if (!_authResumedController.isClosed) {
      _authResumedController.close();
    }
  }
}
