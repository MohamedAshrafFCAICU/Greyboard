import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import '../../../../core/cache/sync_cache_provider.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/services/storage_service.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/i_notifications_repository.dart';
import '../models/app_notification_model.dart';

abstract interface class INotificationsLocalDataSource {
  NotificationsCacheSnapshot? getCachedSync();

  List<AppNotification> getCachedNotifications();

  Future<List<AppNotification>> saveNotificationsSnapshot(
    List<AppNotification> items, {
    bool markHydrated = false,
  });

  Future<List<AppNotification>> patchMarkRead(String notificationId);

  Future<List<AppNotification>> patchMarkAllRead();
}

class NotificationsLocalDataSourceImpl
    implements INotificationsLocalDataSource {
  static const String _notificationsKey = 'notifications_items';
  static const String _hydrationDomain = 'notifications';

  final StorageService storageService;

  const NotificationsLocalDataSourceImpl({required this.storageService});

  Box<String>? get _box =>
      storageService.getUserBox(StorageKeys.notificationsBox);

  @override
  NotificationsCacheSnapshot? getCachedSync() {
    if (!isScopedBoxReadySync(storageService, () => _box)) return null;

    final box = _box!;
    final hasData = box.containsKey(_notificationsKey);
    final isHydrated = safeIsBoxHydrated(storageService, _hydrationDomain);
    if (!hasData && !isHydrated) return null;

    return NotificationsCacheSnapshot(
      notifications: getCachedNotifications(),
      isHydrated: isHydrated,
    );
  }

  @override
  List<AppNotification> getCachedNotifications() {
    final box = _box;
    if (box == null || !box.isOpen) return const <AppNotification>[];

    final raw = box.get(_notificationsKey);
    if (raw == null || raw.trim().isEmpty) return const <AppNotification>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const <AppNotification>[];
      final rawItems = decoded['items'];
      if (rawItems is! List) return const <AppNotification>[];

      final list = <AppNotification>[];
      for (final entry in rawItems) {
        if (entry is! Map) continue;
        final model = AppNotificationModel.fromLocalJson(
          Map<String, dynamic>.from(entry),
        );
        if (model != null) list.add(model);
      }
      list.sort((a, b) => b.createdOn.compareTo(a.createdOn));
      return List<AppNotification>.unmodifiable(list);
    } catch (_) {
      return const <AppNotification>[];
    }
  }

  @override
  Future<List<AppNotification>> saveNotificationsSnapshot(
    List<AppNotification> items, {
    bool markHydrated = false,
  }) async {
    final sorted = List<AppNotification>.of(items)
      ..sort((a, b) => b.createdOn.compareTo(a.createdOn));
    final unmodifiable = List<AppNotification>.unmodifiable(sorted);

    final box = _box;
    if (box != null && box.isOpen) {
      final payload = <String, dynamic>{
        '_schemaVersion': AppNotificationModel.currentSchemaVersion,
        'items': unmodifiable
            .map((e) => AppNotificationModel.fromEntity(e).toLocalJson())
            .toList(growable: false),
      };
      await box.put(_notificationsKey, jsonEncode(payload));
      if (markHydrated) {
        await storageService.setBoxHydrated(_hydrationDomain, true);
      }
    }
    return unmodifiable;
  }

  @override
  Future<List<AppNotification>> patchMarkRead(String notificationId) async {
    final current = getCachedNotifications();
    if (current.isEmpty) return current;
    final updated = current
        .map((n) => n.id == notificationId ? n.copyWith(isRead: true) : n)
        .toList(growable: false);
    return saveNotificationsSnapshot(updated);
  }

  @override
  Future<List<AppNotification>> patchMarkAllRead() async {
    final current = getCachedNotifications();
    if (current.isEmpty) return current;
    final updated = current
        .map((n) => n.isRead ? n : n.copyWith(isRead: true))
        .toList(growable: false);
    return saveNotificationsSnapshot(updated);
  }
}
