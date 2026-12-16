import 'package:flutter_test/flutter_test.dart';
import 'package:grey_board/core/routing/app_router.dart';
import 'package:grey_board/features/auth/presentation/bloc/auth_state.dart';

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
  });
}
