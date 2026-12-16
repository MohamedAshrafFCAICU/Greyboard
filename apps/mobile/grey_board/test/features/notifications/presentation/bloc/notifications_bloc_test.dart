import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/errors/failures.dart';
import 'package:grey_board/core/services/notifications_refresh_bus.dart';
import 'package:grey_board/features/notifications/domain/entities/app_notification.dart';
import 'package:grey_board/features/notifications/domain/repositories/i_notifications_repository.dart';
import 'package:grey_board/features/notifications/domain/usecases/get_notifications_usecase.dart';
import 'package:grey_board/features/notifications/domain/usecases/mark_all_notifications_read_usecase.dart';
import 'package:grey_board/features/notifications/domain/usecases/mark_notification_read_usecase.dart';
import 'package:grey_board/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:grey_board/features/notifications/presentation/bloc/notifications_event.dart';
import 'package:grey_board/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationsRepository extends Mock
    implements INotificationsRepository {}

void main() {
  late _MockNotificationsRepository repository;

  AppNotification makeNotif(String id, {bool isRead = false}) =>
      AppNotification(
        id: id,
        userId: 'u1',
        courseId: 'c1',
        courseName: 'Algorithms',
        type: AppNotificationType.newAssignment,
        title: 'Assignment $id',
        message: 'Due soon',
        isRead: isRead,
        createdOn: DateTime.utc(2026, 12, 16, 12),
      );

  NotificationsBloc buildBloc() => NotificationsBloc(
    repository: repository,
    getNotificationsUseCase: GetNotificationsUseCase(repository),
    markNotificationReadUseCase: MarkNotificationReadUseCase(repository),
    markAllNotificationsReadUseCase: MarkAllNotificationsReadUseCase(
      repository,
    ),
  );

  setUp(() {
    repository = _MockNotificationsRepository();
    when(() => repository.getCachedSync()).thenReturn(null);
    when(() => repository.resetHydration()).thenReturn(null);
  });

  test('seeds 0ms initial loaded state when cache snapshot exists', () {
    when(() => repository.getCachedSync()).thenReturn(
      NotificationsCacheSnapshot(
        notifications: [makeNotif('n1')],
        isHydrated: true,
      ),
    );

    final bloc = buildBloc();
    expect(bloc.state.status, NotificationsStatus.loaded);
    expect(bloc.state.notifications.length, 1);
    expect(bloc.state.unreadCount, 1);
    bloc.close();
  });

  blocTest<NotificationsBloc, NotificationsState>(
    'loads notifications, optimistically marks one read, and reverts on failure',
    setUp: () {
      when(() => repository.getTopNotifications(top: 15, forceRefresh: false))
          .thenAnswer((_) async => Right([makeNotif('n1'), makeNotif('n2')]));
      when(() => repository.markAsRead('n1'))
          .thenAnswer((_) async => const Left(ServerFailure('Server error')));
    },
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const NotificationsLoadRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const NotificationMarkedRead('n1'));
    },
    verify: (bloc) {
      expect(bloc.state.unreadCount, 2);
      expect(bloc.state.actionError, 'Server error');
    },
  );

  blocTest<NotificationsBloc, NotificationsState>(
    'marks all read and resets cleanly',
    setUp: () {
      when(() => repository.getTopNotifications(top: 15, forceRefresh: false))
          .thenAnswer((_) async => Right([makeNotif('n1'), makeNotif('n2')]));
      when(() => repository.markAllAsRead())
          .thenAnswer((_) async => const Right(null));
    },
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const NotificationsLoadRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const NotificationsAllMarkedRead());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.unreadCount, 0);
      bloc.add(const NotificationsResetRequested());
    },
    verify: (bloc) {
      expect(bloc.state, const NotificationsState());
      verify(() => repository.resetHydration()).called(1);
    },
  );

  test('quietly refreshes notifications via NotificationsRefreshBus without flashing loading', () async {
    final bus = NotificationsRefreshBus(defaultMinInterval: Duration.zero);
    when(() => repository.getTopNotifications(top: 15, forceRefresh: true))
        .thenAnswer((_) async => Right([makeNotif('n-bus')]));

    final bloc = NotificationsBloc(
      repository: repository,
      getNotificationsUseCase: GetNotificationsUseCase(repository),
      markNotificationReadUseCase: MarkNotificationReadUseCase(repository),
      markAllNotificationsReadUseCase: MarkAllNotificationsReadUseCase(
        repository,
      ),
      refreshBus: bus,
    );

    final statuses = <NotificationsStatus>[];
    final sub = bloc.stream.listen((s) => statuses.add(s.status));

    bus.requestRefresh();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(statuses, isNot(contains(NotificationsStatus.loading)));
    expect(bloc.state.notifications.map((n) => n.id), contains('n-bus'));

    await sub.cancel();
    await bloc.close();
    bus.dispose();
  });
}
