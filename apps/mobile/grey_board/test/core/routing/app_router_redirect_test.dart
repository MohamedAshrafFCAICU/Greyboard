import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/l10n/l10n_extension.dart';
import 'package:grey_board/core/routing/app_router.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_state.dart';
import 'package:grey_board/features/notifications/domain/entities/app_notification.dart';
import 'package:grey_board/features/notifications/domain/repositories/i_notifications_repository.dart';
import 'package:grey_board/features/notifications/domain/usecases/get_notifications_usecase.dart';
import 'package:grey_board/features/notifications/domain/usecases/mark_all_notifications_read_usecase.dart';
import 'package:grey_board/features/notifications/domain/usecases/mark_notification_read_usecase.dart';
import 'package:grey_board/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:grey_board/features/notifications/presentation/widgets/notification_bell_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationsRepo extends Mock implements INotificationsRepository {}

void main() {
  group('AppRouter.computeRedirect', () {
    test('blocks unauthenticated access to protected routes and allows public auth routes', () {
      expect(
        AppRouter.computeRedirect(
          rawPath: '/courses',
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/admin/../courses',
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/confirm-email',
          authStatus: AuthStatus.unauthenticated,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/confirm-email-change',
          authStatus: AuthStatus.unauthenticated,
        ),
        isNull,
      );
    });

    test('forces incomplete SSO users to /complete-profile and keeps /confirm-email-change open', () {
      expect(
        AppRouter.computeRedirect(
          rawPath: '/courses',
          authStatus: AuthStatus.needsProfileCompletion,
        ),
        equals('/complete-profile'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/complete-profile',
          authStatus: AuthStatus.needsProfileCompletion,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/confirm-email-change',
          authStatus: AuthStatus.needsProfileCompletion,
        ),
        isNull,
      );
    });

    test('isolates Admin strictly to /admin and /settings, defending against path traversal', () {
      expect(
        AppRouter.computeRedirect(
          rawPath: '/courses',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/admin/../courses',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/admin',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/settings',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        isNull,
      );
    });

    test('blocks non-Admin users from /admin', () {
      expect(
        AppRouter.computeRedirect(
          rawPath: '/admin',
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        equals('/courses'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/login',
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        equals('/courses'),
      );
    });

    test('permits /change-email and /change-password for both authenticated non-Admin and Admin users while keeping /profile blocked for Admin', () {
      expect(
        AppRouter.computeRedirect(
          rawPath: '/change-email',
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/change-password',
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/change-email',
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/change-password',
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/change-email',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/change-password',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/profile',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
    });

    test('protects /courses/:courseId for authenticated non-Admin only and blocks Admin', () {
      expect(
        AppRouter.computeRedirect(
          rawPath: '/courses/abc-123',
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/courses/abc-123',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/admin/../courses/abc-123',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/courses/abc-123',
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/courses/abc-123/people',
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/admin/../courses/abc-123/grades',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/courses/abc-123/announcements',
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
    });

    test('protects /calendar and formats courseCalendarLocation cleanly', () {
      expect(
        AppRouter.courseCalendarLocation('c1'),
        equals('/courses/c1/calendar'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/calendar',
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/calendar',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/calendar',
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
    });

    test('protects /courses/:courseId/quizzes/:quizId/take for authenticated non-Admin only', () {
      final takePath = AppRouter.quizTakeLocation('c1', 'q1');
      expect(takePath, equals('/courses/c1/quizzes/q1/take'));
      expect(
        AppRouter.computeRedirect(
          rawPath: takePath,
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: takePath,
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: takePath,
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
    });

    test('protects /courses/:courseId/quizzes/:quizId/submissions for authenticated non-Admin only', () {
      final subsPath = AppRouter.quizSubmissionsLocation('c1', 'q1');
      expect(subsPath, equals('/courses/c1/quizzes/q1/submissions'));
      expect(
        AppRouter.computeRedirect(
          rawPath: subsPath,
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: subsPath,
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: subsPath,
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
    });

    test('protects /courses/:courseId/live-sessions/:sessionId/room for authenticated non-Admin only', () {
      final roomPath = AppRouter.liveSessionRoomLocation('c1', 's1');
      expect(roomPath, equals('/courses/c1/live-sessions/s1/room'));
      expect(
        AppRouter.computeRedirect(
          rawPath: roomPath,
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: roomPath,
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: roomPath,
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
    });

    test('allows /notifications for Student/Instructor and redirects Admin to /admin', () {
      expect(
        AppRouter.computeRedirect(
          rawPath: AppRouter.notificationsPath,
          authStatus: AuthStatus.unauthenticated,
        ),
        equals('/login'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: AppRouter.notificationsPath,
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: '/admin/../notifications',
          authStatus: AuthStatus.authenticated,
          isAdmin: true,
        ),
        equals('/admin'),
      );
      expect(
        AppRouter.computeRedirect(
          rawPath: AppRouter.notificationsPath,
          authStatus: AuthStatus.authenticated,
          isAdmin: false,
        ),
        isNull,
      );
    });
  });

  group('NotificationBellButton', () {
    testWidgets('displays unread badge count and fires onPressed', (
      tester,
    ) async {
      final repo = _MockNotificationsRepo();
      when(() => repo.getCachedSync()).thenReturn(
        NotificationsCacheSnapshot(
          notifications: [
            AppNotification(
              id: 'n1',
              userId: 'u1',
              courseId: 'c1',
              courseName: 'CS101',
              type: AppNotificationType.newQuiz,
              title: 'Quiz 1',
              message: 'Live now',
              isRead: false,
              createdOn: DateTime.utc(2026, 12, 16),
            ),
          ],
          isHydrated: true,
        ),
      );
      final bloc = NotificationsBloc(
        repository: repo,
        getNotificationsUseCase: GetNotificationsUseCase(repo),
        markNotificationReadUseCase: MarkNotificationReadUseCase(repo),
        markAllNotificationsReadUseCase: MarkAllNotificationsReadUseCase(repo),
      );
      addTearDown(bloc.close);

      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: NotificationBellButton(
              bloc: bloc,
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(
        find.byKey(const Key('shell_notification_unread_badge')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('shell_notification_bell_button')));
      expect(tapped, isTrue);
    });
  });
}
