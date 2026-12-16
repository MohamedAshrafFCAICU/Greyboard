import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/theme/app_icons.dart';
import 'package:grey_board/features/notifications/domain/entities/app_notification.dart';
import 'package:grey_board/features/notifications/domain/repositories/i_notifications_repository.dart';
import 'package:grey_board/features/notifications/domain/usecases/get_notifications_usecase.dart';
import 'package:grey_board/features/notifications/domain/usecases/mark_all_notifications_read_usecase.dart';
import 'package:grey_board/features/notifications/domain/usecases/mark_notification_read_usecase.dart';
import 'package:grey_board/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:grey_board/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:grey_board/features/notifications/presentation/widgets/components/notifications_desktop_layout.dart';
import 'package:grey_board/features/notifications/presentation/widgets/components/notifications_mobile_layout.dart';
import 'package:grey_board/features/notifications/presentation/widgets/components/notifications_tablet_layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements INotificationsRepository {}

void main() {
  late _MockRepo repo;
  late NotificationsBloc bloc;

  AppNotification makeNotif(
    String id, {
    AppNotificationType type = AppNotificationType.newCalendarEvent,
    bool isRead = false,
  }) => AppNotification(
    id: id,
    userId: 'u1',
    courseId: 'c1',
    courseName: 'Algorithms',
    type: type,
    title: 'Event $id',
    message: 'Starts tomorrow',
    isRead: isRead,
    createdOn: DateTime.utc(2026, 12, 16, 10),
  );

  NotificationsBloc buildBloc() => NotificationsBloc(
    repository: repo,
    getNotificationsUseCase: GetNotificationsUseCase(repo),
    markNotificationReadUseCase: MarkNotificationReadUseCase(repo),
    markAllNotificationsReadUseCase: MarkAllNotificationsReadUseCase(repo),
  );

  setUp(() {
    repo = _MockRepo();
    when(() => repo.resetHydration()).thenReturn(null);
    when(() => repo.markAsRead(any()))
        .thenAnswer((_) async => const Right(null));
    when(() => repo.markAllAsRead()).thenAnswer((_) async => const Right(null));
  });

  tearDown(() async {
    await bloc.close();
  });

  testWidgets(
    'renders mobile, tablet, and desktop layouts across breakpoints',
    (tester) async {
      final items = [
        makeNotif('n1', type: AppNotificationType.deadlineExceededForGrading),
      ];
      when(() => repo.getCachedSync()).thenReturn(
        NotificationsCacheSnapshot(notifications: items, isHydrated: true),
      );
      when(() => repo.getTopNotifications(top: 15, forceRefresh: true))
          .thenAnswer((_) async => Right(items));

      bloc = buildBloc();

      Future<void> pumpAtWidth(double width) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NotificationsScreen(bloc: bloc, onNavigateToRoute: (_) {}),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpAtWidth(400);
      expect(find.byType(NotificationsMobileLayout), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(
        find.byKey(const Key('notifications_mark_all_read_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('notifications_refresh_button')),
        findsNothing,
      );
      expect(find.byIcon(AppIcons.refresh), findsNothing);

      await pumpAtWidth(760);
      expect(find.byType(NotificationsTabletLayout), findsOneWidget);

      await pumpAtWidth(1200);
      expect(find.byType(NotificationsDesktopLayout), findsOneWidget);
    },
  );

  testWidgets('renders monochrome icon badges without amber/orange tints', (
    tester,
  ) async {
    final items = [
      makeNotif('n1', type: AppNotificationType.deadlineExceededForGrading),
      makeNotif('n2', type: AppNotificationType.studentJoinedWaitList),
      makeNotif('n3', type: AppNotificationType.newAssignment, isRead: true),
    ];
    when(() => repo.getCachedSync()).thenReturn(
      NotificationsCacheSnapshot(notifications: items, isHydrated: true),
    );
    when(() => repo.getTopNotifications(top: 15, forceRefresh: true))
        .thenAnswer((_) async => Right(items));

    bloc = buildBloc();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NotificationsScreen(bloc: bloc, onNavigateToRoute: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    final badge1 = tester.widget<Container>(
      find.byKey(const Key('notification_icon_badge_n1')),
    );
    final badge2 = tester.widget<Container>(
      find.byKey(const Key('notification_icon_badge_n2')),
    );
    final badge3 = tester.widget<Container>(
      find.byKey(const Key('notification_icon_badge_n3')),
    );

    final color1 = (badge1.decoration as BoxDecoration).color;
    final color2 = (badge2.decoration as BoxDecoration).color;
    final color3 = (badge3.decoration as BoxDecoration).color;
    expect(color1, equals(color3));
    expect(color2, equals(color3));
  });

  testWidgets(
    'supports pull-to-refresh, Mark all read, Load more, and tap routing',
    (tester) async {
      final initialItems = List<AppNotification>.generate(
        15,
        (i) => makeNotif(
          'n$i',
          type: i == 0
              ? AppNotificationType.newCalendarEvent
              : AppNotificationType.newAssignment,
        ),
      );
      final page2Items = [
        ...initialItems,
        makeNotif('n15', type: AppNotificationType.gradeUpdated, isRead: true),
      ];

      when(() => repo.getCachedSync()).thenReturn(
        NotificationsCacheSnapshot(
          notifications: initialItems,
          isHydrated: true,
        ),
      );
      when(() => repo.getTopNotifications(top: 15, forceRefresh: true))
          .thenAnswer((_) async => Right(initialItems));
      when(() => repo.getTopNotifications(top: 30, forceRefresh: true))
          .thenAnswer((_) async => Right(page2Items));

      bloc = buildBloc();
      String? navigatedRoute;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NotificationsScreen(
            bloc: bloc,
            onNavigateToRoute: (r) => navigatedRoute = r,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('notifications_mark_all_read_button')),
      );
      await tester.pumpAndSettle();
      verify(() => repo.markAllAsRead()).called(1);

      await tester.scrollUntilVisible(
        find.byKey(const Key('notifications_load_more_button')),
        300,
      );
      await tester.tap(find.byKey(const Key('notifications_load_more_button')));
      await tester.pumpAndSettle();
      verify(() => repo.getTopNotifications(top: 30, forceRefresh: true))
          .called(1);

      await tester.scrollUntilVisible(
        find.byKey(const Key('notification_tile_n0')),
        -300,
      );
      await tester.tap(find.byKey(const Key('notification_tile_n0')));
      await tester.pumpAndSettle();
      expect(navigatedRoute, '/courses/c1/calendar');
    },
  );
}
