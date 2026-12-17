import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// A logger that ensures diagnostic logs are only printed in debug mode.
/// This prevents sensitive data leaks and performance issues in production.
class AppLogger {
  AppLogger._();

  @visibleForTesting
  static bool? debugModeOverride;

  @visibleForTesting
  static void Function(String line)? outputSink;

  static bool get _shouldLog => kDebugMode && (debugModeOverride ?? true);

  /// Returns a safe, payload-free diagnostic classification for [error].
  ///
  /// Avoids calling `error.toString()` because exceptions such as
  /// [DioException] or [FormatException] can embed response bodies,
  /// tokens, or raw JSON snippets.
  static String describeError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      return status != null
          ? 'DioException(status=$status, type=${error.type.name})'
          : 'DioException(type=${error.type.name})';
    }
    return error.runtimeType.toString();
  }

  static void _emitLine(String line) {
    final sink = outputSink;
    if (sink != null) {
      sink(line);
      return;
    }
    // ignore: avoid_print
    print(line);
  }

  static void _emit(
    String tag,
    String message, [
    Object? error,
    StackTrace? stackTrace,
  ]) {
    if (!_shouldLog) return;
    final String timestamp = DateTime.now().toIso8601String().split('T').last;
    _emitLine('[$timestamp] [$tag]: $message');
    if (error != null) {
      _emitLine('Error: $error');
    }
    if (stackTrace != null) {
      _emitLine('StackTrace: $stackTrace');
    }
  }

  static void log(String message, [Object? error, StackTrace? stackTrace]) {
    _emit('APP_LOG', message, error, stackTrace);
  }

  static void info(String message) {
    _emit('APP_INFO', message);
  }

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (_shouldLog) {
      _emit('APP_ERROR', message, error, stackTrace);
    } else {
      // In production, you might want to send this to Crashlytics or Sentry
      // FirebaseCrashlytics.instance.recordError(error, stackTrace, reason: message);
    }
  }

  static void warning(String message) {
    _emit('APP_WARNING', message);
  }
}
