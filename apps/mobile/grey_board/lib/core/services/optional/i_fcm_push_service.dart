import 'package:equatable/equatable.dart';

/// Lightweight, Firebase-agnostic incoming push message DTO so domain and BLoC
/// layers never depend directly on `firebase_messaging` types.
class FcmIncomingMessage extends Equatable {
  final Map<String, dynamic> data;
  final String? title;
  final String? body;

  const FcmIncomingMessage({required this.data, this.title, this.body});

  @override
  List<Object?> get props => [data, title, body];
}

/// Injectable Firebase Cloud Messaging abstraction with safe no-op degradation
/// on unsupported platforms (Windows/Linux/tests) or when Firebase config files
/// are not yet present.
abstract class IFcmPushService {
  /// Whether Firebase & FCM initialized successfully on this platform.
  bool get isAvailable;

  /// Backend wire platform string: `'Android'`, `'iOS'`, or `'Web'`.
  String get platformName;

  /// Human-readable default device name (`<= 150` chars, zero `dart:io`).
  String get defaultDeviceName;

  /// Stream of rotated FCM registration tokens.
  Stream<String> get onTokenRefresh;

  /// Stream of push messages received while the app is in the foreground.
  Stream<FcmIncomingMessage> get onForegroundMessage;

  /// Stream of push messages tapped while the app was backgrounded.
  Stream<FcmIncomingMessage> get onMessageOpenedApp;

  /// Initializes Firebase + FCM listeners safely (never throws).
  Future<void> init();

  /// Returns the current FCM registration token, or `null` if unavailable.
  Future<String?> getToken();

  /// Consumes and returns the one-shot cold-start launch push message (if any).
  FcmIncomingMessage? consumeInitialMessage();

  /// Releases internal stream subscriptions.
  Future<void> dispose();
}
