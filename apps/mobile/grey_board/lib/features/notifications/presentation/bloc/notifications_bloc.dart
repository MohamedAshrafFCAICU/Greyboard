import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/notifications_refresh_bus.dart';
import '../../../../core/utils/field_update.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/i_notifications_repository.dart';
import '../../domain/usecases/get_notifications_usecase.dart';
import '../../domain/usecases/mark_all_notifications_read_usecase.dart';
import '../../domain/usecases/mark_notification_read_usecase.dart';
import 'notifications_event.dart';
import 'notifications_state.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  final INotificationsRepository repository;
  final GetNotificationsUseCase getNotificationsUseCase;
  final MarkNotificationReadUseCase markNotificationReadUseCase;
  final MarkAllNotificationsReadUseCase markAllNotificationsReadUseCase;
  final NotificationsRefreshBus? refreshBus;

  int _loadSeq = 0;
  StreamSubscription<void>? _refreshSub;

  NotificationsBloc({
    required this.repository,
    required this.getNotificationsUseCase,
    required this.markNotificationReadUseCase,
    required this.markAllNotificationsReadUseCase,
    this.refreshBus,
  }) : super(_seedInitialState(repository)) {
    on<NotificationsLoadRequested>(_onLoadRequested);
    on<NotificationsRefreshRequested>(_onRefreshRequested);
    on<NotificationsLoadMoreRequested>(_onLoadMoreRequested);
    on<NotificationMarkedRead>(_onMarkedRead);
    on<NotificationsAllMarkedRead>(_onAllMarkedRead);
    on<NotificationsFeedbackCleared>(_onFeedbackCleared);
    on<NotificationsResetRequested>(_onResetRequested);

    _refreshSub = refreshBus?.stream.listen((_) {
      if (!isClosed) add(const NotificationsRefreshRequested());
    });
  }

  @override
  Future<void> close() async {
    await _refreshSub?.cancel();
    return super.close();
  }

  static NotificationsState _seedInitialState(INotificationsRepository repo) {
    final snapshot = repo.getCachedSync();
    if (snapshot == null || !snapshot.hasSeedableCache) {
      return const NotificationsState();
    }
    return NotificationsState(
      status: NotificationsStatus.loaded,
      notifications: snapshot.notifications,
      hasMore:
          snapshot.notifications.length >= NotificationsState.defaultPageSize,
      hasVisibleContent: true,
    );
  }

  Future<void> _onLoadRequested(
    NotificationsLoadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final seq = ++_loadSeq;

    if (!event.silent && !state.hasVisibleContent) {
      emit(state.copyWith(status: NotificationsStatus.loading));
    }

    final result = await getNotificationsUseCase(
      top: state.currentTop,
      forceRefresh: event.forceRefresh,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) {
        if (state.hasVisibleContent) {
          if (!event.silent && !failure.isPassiveConnectivityFailure) {
            emit(
              state.copyWith(
                actionError: FieldUpdate(failure.message),
                actionTimestamp: FieldUpdate(DateTime.now()),
              ),
            );
          }
          return;
        }
        emit(
          state.copyWith(
            status: NotificationsStatus.error,
            actionError: FieldUpdate(failure.message),
            actionTimestamp: FieldUpdate(DateTime.now()),
          ),
        );
      },
      (items) {
        final canLoadMore =
            items.length >= state.currentTop &&
            state.currentTop < NotificationsState.maxTopLimit;
        emit(
          state.copyWith(
            status: NotificationsStatus.loaded,
            notifications: items,
            hasMore: canLoadMore,
            hasVisibleContent: true,
            actionError: const FieldUpdate(null),
          ),
        );
      },
    );
  }

  Future<void> _onRefreshRequested(
    NotificationsRefreshRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final seq = ++_loadSeq;
    final result = await getNotificationsUseCase(
      top: state.currentTop,
      forceRefresh: true,
    );
    if (seq != _loadSeq) return;

    result.fold((_) {}, (items) {
      final canLoadMore =
          items.length >= state.currentTop &&
          state.currentTop < NotificationsState.maxTopLimit;
      emit(
        state.copyWith(
          status: NotificationsStatus.loaded,
          notifications: items,
          hasMore: canLoadMore,
          hasVisibleContent: true,
        ),
      );
    });
  }

  Future<void> _onLoadMoreRequested(
    NotificationsLoadMoreRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore) return;
    if (state.currentTop >= NotificationsState.maxTopLimit) {
      emit(state.copyWith(hasMore: false));
      return;
    }

    final seq = ++_loadSeq;
    final prevCount = state.notifications.length;
    final nextTop = math.min(
      state.currentTop + NotificationsState.defaultPageSize,
      NotificationsState.maxTopLimit,
    );

    emit(state.copyWith(isLoadingMore: true));

    final result = await getNotificationsUseCase(
      top: nextTop,
      forceRefresh: true,
    );
    if (seq != _loadSeq) return;

    result.fold(
      (failure) {
        emit(
          state.copyWith(
            isLoadingMore: false,
            actionError: failure.isPassiveConnectivityFailure
                ? null
                : FieldUpdate(failure.message),
            actionTimestamp: failure.isPassiveConnectivityFailure
                ? null
                : FieldUpdate(DateTime.now()),
          ),
        );
      },
      (items) {
        final hasMore =
            items.length > prevCount &&
            items.length >= nextTop &&
            nextTop < NotificationsState.maxTopLimit;
        emit(
          state.copyWith(
            status: NotificationsStatus.loaded,
            notifications: items,
            currentTop: nextTop,
            hasMore: hasMore,
            isLoadingMore: false,
            hasVisibleContent: true,
          ),
        );
      },
    );
  }

  Future<void> _onMarkedRead(
    NotificationMarkedRead event,
    Emitter<NotificationsState> emit,
  ) async {
    final target = state.notifications
        .where((n) => n.id == event.notificationId)
        .firstOrNull;
    if (target == null || target.isRead) return;

    final previous = state.notifications;
    final optimistic = List<AppNotification>.unmodifiable(
      previous.map(
        (n) => n.id == event.notificationId ? n.copyWith(isRead: true) : n,
      ),
    );
    emit(state.copyWith(notifications: optimistic));

    final result = await markNotificationReadUseCase(event.notificationId);
    result.fold((failure) {
      emit(
        state.copyWith(
          notifications: previous,
          actionError: failure.isPassiveConnectivityFailure
              ? null
              : FieldUpdate(failure.message),
          actionTimestamp: failure.isPassiveConnectivityFailure
              ? null
              : FieldUpdate(DateTime.now()),
        ),
      );
    }, (_) {});
  }

  Future<void> _onAllMarkedRead(
    NotificationsAllMarkedRead event,
    Emitter<NotificationsState> emit,
  ) async {
    if (!state.hasUnread || state.isMarkingAllRead) return;

    final previous = state.notifications;
    final optimistic = List<AppNotification>.unmodifiable(
      previous.map((n) => n.isRead ? n : n.copyWith(isRead: true)),
    );
    emit(state.copyWith(notifications: optimistic, isMarkingAllRead: true));

    final result = await markAllNotificationsReadUseCase();
    result.fold(
      (failure) {
        emit(
          state.copyWith(
            notifications: previous,
            isMarkingAllRead: false,
            actionError: FieldUpdate(failure.message),
            actionTimestamp: FieldUpdate(DateTime.now()),
          ),
        );
      },
      (_) {
        emit(
          state.copyWith(
            isMarkingAllRead: false,
            actionMessage: const FieldUpdate('marked_all_read'),
            actionTimestamp: FieldUpdate(DateTime.now()),
          ),
        );
      },
    );
  }

  void _onFeedbackCleared(
    NotificationsFeedbackCleared event,
    Emitter<NotificationsState> emit,
  ) {
    emit(
      state.copyWith(
        actionMessage: const FieldUpdate(null),
        actionError: const FieldUpdate(null),
      ),
    );
  }

  void _onResetRequested(
    NotificationsResetRequested event,
    Emitter<NotificationsState> emit,
  ) {
    _loadSeq++;
    refreshBus?.resetThrottle();
    repository.resetHydration();
    emit(const NotificationsState());
  }
}
