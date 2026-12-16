import 'package:equatable/equatable.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => [];
}

final class NotificationsLoadRequested extends NotificationsEvent {
  final bool forceRefresh;
  final bool silent;

  const NotificationsLoadRequested({
    this.forceRefresh = false,
    this.silent = false,
  });

  @override
  List<Object?> get props => [forceRefresh, silent];
}

final class NotificationsRefreshRequested extends NotificationsEvent {
  const NotificationsRefreshRequested();
}

final class NotificationsLoadMoreRequested extends NotificationsEvent {
  const NotificationsLoadMoreRequested();
}

final class NotificationMarkedRead extends NotificationsEvent {
  final String notificationId;

  const NotificationMarkedRead(this.notificationId);

  @override
  List<Object?> get props => [notificationId];
}

final class NotificationsAllMarkedRead extends NotificationsEvent {
  const NotificationsAllMarkedRead();
}

final class NotificationsFeedbackCleared extends NotificationsEvent {
  const NotificationsFeedbackCleared();
}

final class NotificationsResetRequested extends NotificationsEvent {
  const NotificationsResetRequested();
}
