import 'package:equatable/equatable.dart';

import '../../../../core/utils/field_update.dart';
import '../../domain/entities/app_notification.dart';

enum NotificationsStatus { initial, loading, loaded, error }

class NotificationsState extends Equatable {
  static const int defaultPageSize = 15;
  static const int maxTopLimit = 100;

  final NotificationsStatus status;
  final List<AppNotification> notifications;
  final int currentTop;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isMarkingAllRead;
  final bool hasVisibleContent;
  final String? actionMessage;
  final String? actionError;
  final DateTime? actionTimestamp;

  const NotificationsState({
    this.status = NotificationsStatus.initial,
    this.notifications = const <AppNotification>[],
    this.currentTop = defaultPageSize,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.isMarkingAllRead = false,
    this.hasVisibleContent = false,
    this.actionMessage,
    this.actionError,
    this.actionTimestamp,
  });

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  bool get hasUnread => unreadCount > 0;

  NotificationsState copyWith({
    NotificationsStatus? status,
    List<AppNotification>? notifications,
    int? currentTop,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isMarkingAllRead,
    bool? hasVisibleContent,
    FieldUpdate<String?>? actionMessage,
    FieldUpdate<String?>? actionError,
    FieldUpdate<DateTime?>? actionTimestamp,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      notifications: notifications ?? this.notifications,
      currentTop: currentTop ?? this.currentTop,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isMarkingAllRead: isMarkingAllRead ?? this.isMarkingAllRead,
      hasVisibleContent: hasVisibleContent ?? this.hasVisibleContent,
      actionMessage: actionMessage != null
          ? actionMessage.value
          : this.actionMessage,
      actionError: actionError != null ? actionError.value : this.actionError,
      actionTimestamp: actionTimestamp != null
          ? actionTimestamp.value
          : this.actionTimestamp,
    );
  }

  @override
  List<Object?> get props => [
    status,
    notifications,
    currentTop,
    hasMore,
    isLoadingMore,
    isMarkingAllRead,
    hasVisibleContent,
    actionMessage,
    actionError,
    actionTimestamp,
  ];
}
