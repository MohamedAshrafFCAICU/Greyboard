import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Structured payload carried by OS local notifications for navigation & read-sync.
class LocalNotificationTapPayload {
  final String route;
  final int? notificationId;
  final String? notificationGuid;

  const LocalNotificationTapPayload({
    required this.route,
    this.notificationId,
    this.notificationGuid,
  });

  String encode() {
    final trimmedGuid = notificationGuid?.trim();
    return jsonEncode(<String, dynamic>{
      'route': route,
      if (notificationId != null) 'notificationId': notificationId,
      if (trimmedGuid != null && trimmedGuid.isNotEmpty)
        'notificationGuid': trimmedGuid,
    });
  }

  /// Parses structured JSON payload or falls back cleanly to plain route strings.
  static LocalNotificationTapPayload? tryParse(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final rawRoute = (decoded['route'] as String?)?.trim() ?? '';
          final route = rawRoute.isNotEmpty ? rawRoute : '/notifications';
          final notifIdRaw = decoded['notificationId'];
          final guidRaw = decoded['notificationGuid']?.toString().trim();
          return LocalNotificationTapPayload(
            route: route,
            notificationId: notifIdRaw is num ? notifIdRaw.toInt() : null,
            notificationGuid: (guidRaw != null && guidRaw.isNotEmpty)
                ? guidRaw
                : null,
          );
        }
      } catch (_) {}
    }
    return LocalNotificationTapPayload(route: trimmed);
  }
}

abstract class INotificationService {
  Future<void> init({ValueChanged<String?>? onNotificationTap});
  String? consumePendingLaunchPayload();
  Future<bool> requestPermission();
  Future<bool> areNotificationsGranted();
  Future<bool> openNotificationSettings();
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? channelId,
  });
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAtUtc,
    String? payload,
  });
  Future<void> cancel(int id);
  Future<void> cancelAll();
}
