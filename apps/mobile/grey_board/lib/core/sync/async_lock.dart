import 'dart:async';

/// Provides mutual exclusion for asynchronous operations.
class AsyncLock {
  Future<void>? _last;

  /// Executes [computation] sequentially, waiting for any previously scheduled
  /// computation to finish before starting.
  Future<T> synchronized<T>(FutureOr<T> Function() computation) async {
    final previous = _last;
    final completer = Completer<void>();
    _last = completer.future;

    if (previous != null) {
      try {
        await previous;
      } catch (_) {}
    }

    try {
      return await computation();
    } finally {
      completer.complete();
    }
  }
}
