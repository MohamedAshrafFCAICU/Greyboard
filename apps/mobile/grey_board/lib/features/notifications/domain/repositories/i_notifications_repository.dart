import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../entities/app_notification.dart';

/// Synchronous Hive cache snapshot for 0ms notifications seeding.
class NotificationsCacheSnapshot extends Equatable {
  final List<AppNotification> notifications;
  final bool isHydrated;

  const NotificationsCacheSnapshot({
    required this.notifications,
    required this.isHydrated,
  });

  bool get hasSeedableCache => notifications.isNotEmpty || isHydrated;

  @override
  List<Object?> get props => [notifications, isHydrated];
}

abstract interface class INotificationsRepository {
  NotificationsCacheSnapshot? getCachedSync();

  Future<Either<Failure, List<AppNotification>>> getTopNotifications({
    required int top,
    bool forceRefresh = false,
  });

  Future<Either<Failure, void>> markAsRead(String notificationId);

  Future<Either<Failure, void>> markAllAsRead();

  void resetHydration();
}
