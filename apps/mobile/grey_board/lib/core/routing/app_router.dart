import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/presentation/screens/admin_placeholder_screen.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/presentation/screens/complete_profile_screen.dart';
import '../../features/auth/presentation/screens/confirm_email_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/utils/auth_route_args.dart';
import '../../features/courses/domain/entities/course_workspace_tab.dart';
import '../../features/courses/presentation/screens/archived_courses_screen.dart';
import '../../features/courses/presentation/screens/assignment_submissions_screen.dart';
import '../../features/courses/presentation/screens/course_workspace_screen.dart';
import '../../features/courses/presentation/screens/courses_screen.dart';
import '../../features/courses/presentation/screens/live_session_room_screen.dart';
import '../../features/courses/presentation/screens/quiz_submissions_screen.dart';
import '../../features/courses/presentation/screens/quiz_take_screen.dart';
import '../../features/courses/presentation/utils/assignment_submissions_route_args.dart';
import '../../features/courses/presentation/utils/live_session_room_route_args.dart';
import '../../features/courses/presentation/utils/quiz_submissions_route_args.dart';
import '../../features/courses/presentation/utils/quiz_take_route_args.dart';
import '../../features/calendar/presentation/screens/calendar_screen.dart';
import '../../features/home/presentation/screens/settings_placeholder_screen.dart';
import '../../features/notifications/presentation/bloc/notifications_bloc.dart';
import '../../features/notifications/presentation/bloc/notifications_event.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/notifications/presentation/widgets/notification_bell_button.dart';
import '../../features/profile/domain/usecases/get_user_profile_usecase.dart';
import '../../features/profile/presentation/screens/change_email_screen.dart';
import '../../features/profile/presentation/screens/change_password_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../auth/i_session_controller.dart';
import '../di/injection_container.dart';
import '../l10n/l10n_extension.dart';
import '../services/optional/fcm_push_coordinator.dart';
import '../shell/admin_app_shell.dart';
import '../shell/main_app_shell.dart';
import '../theme/theme.dart';
import '../utils/snackbar_utils.dart';
import '../widgets/app_dialog.dart';
import '../widgets/glass_navigation_bar.dart';
import '../widgets/media_player_screen.dart';
import '../widgets/rbac_guard.dart';
import '../widgets/secure_attachment_viewer_screen.dart';
import 'go_router_refresh_stream.dart';

/// Application routing hub backed by [GoRouter] with RBAC path-traversal
/// normalization, Dual Role Shells (`MainAppShell` & `AdminAppShell`),
/// auth/onboarding guards, and debounced notification/deep-link navigation.
class AppRouter {
  static const String loginPath = '/login';
  static const String signupPath = '/signup';
  static const String confirmEmailPath = '/confirm-email';
  static const String forgotPasswordPath = '/forgetpass';
  static const String forgotPasswordAliasPath = '/forgot-password';
  static const String resetPasswordPath = '/reset-password';
  static const String confirmEmailChangePath = '/confirm-email-change';
  static const String completeProfilePath = '/complete-profile';
  static const String coursesPath = '/courses';
  static const String archivedCoursesPath = '/courses/archived';
  static const String courseDetailPath = '/courses/:courseId';
  static const String courseTabPath = '/courses/:courseId/:tab';
  static const String attachmentPreviewPath =
      '/courses/:courseId/attachment-preview';
  static const String mediaPlayerPath = '/courses/:courseId/media-player';
  static const String assignmentSubmissionsPath =
      '/courses/:courseId/assignments/:assignmentId/submissions';
  static const String quizTakePath = '/courses/:courseId/quizzes/:quizId/take';
  static const String quizSubmissionsPath =
      '/courses/:courseId/quizzes/:quizId/submissions';
  static const String liveSessionRoomPath =
      '/courses/:courseId/live-sessions/:sessionId/room';
  static const String calendarPath = '/calendar';

  static String attachmentPreviewLocation(String courseId) =>
      '/courses/${Uri.encodeComponent(courseId)}/attachment-preview';

  static String mediaPlayerLocation(String courseId) =>
      '/courses/${Uri.encodeComponent(courseId)}/media-player';

  static String assignmentSubmissionsLocation(
    String courseId,
    String assignmentId,
  ) =>
      '/courses/${Uri.encodeComponent(courseId)}/assignments/${Uri.encodeComponent(assignmentId)}/submissions';

  static String quizTakeLocation(String courseId, String quizId) =>
      '/courses/${Uri.encodeComponent(courseId)}/quizzes/${Uri.encodeComponent(quizId)}/take';

  static String quizSubmissionsLocation(String courseId, String quizId) =>
      '/courses/${Uri.encodeComponent(courseId)}/quizzes/${Uri.encodeComponent(quizId)}/submissions';

  static String liveSessionRoomLocation(String courseId, String sessionId) =>
      '/courses/${Uri.encodeComponent(courseId)}/live-sessions/${Uri.encodeComponent(sessionId)}/room';

  static String courseDetailLocation(
    String courseId, {
    CourseWorkspaceTab? tab,
  }) {
    final encodedId = Uri.encodeComponent(courseId);
    if (tab == null) {
      return '/courses/$encodedId';
    }
    return '/courses/$encodedId/${tab.routeSegment}';
  }

  static String courseCalendarLocation(String courseId) =>
      courseDetailLocation(courseId, tab: CourseWorkspaceTab.calendar);

  static const String profilePath = '/profile';
  static const String notificationsPath = '/notifications';
  static const String changeEmailPath = '/change-email';
  static const String changePasswordPath = '/change-password';
  static const String settingsPath = '/settings';
  static const String adminPath = '/admin';

  // Legacy alias kept for core tests referencing `homePath`.
  static const String homePath = coursesPath;

  static const Set<String> publicAuthOnlyPaths = {
    loginPath,
    signupPath,
    confirmEmailPath,
    forgotPasswordPath,
    forgotPasswordAliasPath,
    resetPasswordPath,
  };

  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter? _router;
  static GoRouterRefreshStream? _refreshListenable;
  static DateTime? _lastDeepLinkAt;
  static String? _lastDeepLinkTarget;

  static GoRouter get router => _router ??= createRouter(
    authBloc: sl.isRegistered<AuthBloc>() ? sl<AuthBloc>() : null,
  );

  /// Replaces the active singleton router (useful in widget/integration tests).
  @visibleForTesting
  static void setRouter(GoRouter customRouter) {
    _router = customRouter;
  }

  /// Pure redirect evaluator normalizing paths via [RbacGuard.normalizePath]
  /// before checking auth status, profile-completion gate, and Admin isolation.
  static String? computeRedirect({
    required String rawPath,
    AuthStatus authStatus = AuthStatus.unauthenticated,
    bool isAdmin = false,
  }) {
    final normalized = RbacGuard.normalizePath(rawPath).toLowerCase();

    // Always accessible regardless of authentication state.
    if (normalized == confirmEmailChangePath) {
      return null;
    }

    if (authStatus == AuthStatus.unknown) {
      return normalized == loginPath ? null : loginPath;
    }

    final isAuthed =
        authStatus == AuthStatus.authenticated ||
        authStatus == AuthStatus.needsProfileCompletion;
    final needsCompletion =
        authStatus == AuthStatus.needsProfileCompletion && !isAdmin;

    if (normalized == '/') {
      if (!isAuthed) return loginPath;
      if (needsCompletion) return completeProfilePath;
      return isAdmin ? adminPath : coursesPath;
    }

    if (publicAuthOnlyPaths.contains(normalized)) {
      if (!isAuthed) return null;
      if (needsCompletion) return completeProfilePath;
      return isAdmin ? adminPath : coursesPath;
    }

    if (normalized == completeProfilePath) {
      if (!isAuthed) return loginPath;
      if (isAdmin) return adminPath;
      if (!needsCompletion) return coursesPath;
      return null;
    }

    // All remaining routes require authentication.
    if (!isAuthed) {
      return loginPath;
    }

    if (needsCompletion) {
      return completeProfilePath;
    }

    final isAdminRoute =
        normalized == adminPath || normalized.startsWith('$adminPath/');
    if (isAdmin) {
      if (isAdminRoute ||
          normalized == settingsPath ||
          normalized == changeEmailPath ||
          normalized == changePasswordPath) {
        return null;
      }
      return adminPath;
    }

    if (isAdminRoute) {
      return coursesPath;
    }

    return null;
  }

  /// Creates a configured [GoRouter] instance.
  static GoRouter createRouter({
    AuthBloc? authBloc,
    String? initialLocation,
    Listenable? refreshListenable,
    GlobalKey<NavigatorState>? navigatorKey,
    WidgetBuilder? coursesBuilder,
    WidgetBuilder? archivedBuilder,
    WidgetBuilder? calendarBuilder,
    WidgetBuilder? profileBuilder,
    WidgetBuilder? settingsBuilder,
    WidgetBuilder? adminBuilder,
    List<RouteBase> extraRoutes = const [],
  }) {
    Listenable? effectiveRefresh = refreshListenable;
    if (effectiveRefresh == null && authBloc != null) {
      _refreshListenable?.dispose();
      _refreshListenable = GoRouterRefreshStream(authBloc.stream);
      effectiveRefresh = _refreshListenable;
    }

    String defaultInitial() {
      if (authBloc == null) return loginPath;
      return switch (authBloc.state.status) {
        AuthStatus.authenticated =>
          authBloc.state.isAdmin ? adminPath : coursesPath,
        AuthStatus.needsProfileCompletion =>
          authBloc.state.isAdmin ? adminPath : completeProfilePath,
        AuthStatus.unauthenticated || AuthStatus.unknown => loginPath,
      };
    }

    return GoRouter(
      navigatorKey: navigatorKey ?? rootNavigatorKey,
      initialLocation: initialLocation ?? defaultInitial(),
      refreshListenable: effectiveRefresh,
      redirect: (_, state) {
        final currentStatus =
            authBloc?.state.status ?? AuthStatus.unauthenticated;
        final currentAdmin = authBloc?.state.isAdmin ?? false;
        return computeRedirect(
          rawPath: state.uri.path,
          authStatus: currentStatus,
          isAdmin: currentAdmin,
        );
      },
      onException: (_, state, router) {
        debugPrint('AppRouter: Unknown route "${state.uri}", falling back.');
        final fallback = (authBloc?.state.isAuthenticated ?? false)
            ? ((authBloc?.state.isAdmin ?? false) ? adminPath : coursesPath)
            : loginPath;
        router.go(fallback);
      },
      routes: [
        GoRoute(
          path: loginPath,
          name: 'login',
          builder: (context, state) =>
              LoginScreen(infoMessage: state.uri.queryParameters['info']),
        ),
        GoRoute(
          path: signupPath,
          name: 'signup',
          builder: (context, state) => const SignupScreen(),
        ),
        GoRoute(
          path: confirmEmailPath,
          name: 'confirmEmail',
          builder: (context, state) {
            final args = state.extra is ConfirmEmailRouteArgs
                ? state.extra as ConfirmEmailRouteArgs
                : null;
            return ConfirmEmailScreen(
              initialCode: args?.code ?? state.uri.queryParameters['code'],
              initialIdentifier:
                  args?.identifier ?? state.uri.queryParameters['email'],
              isIdentifierEmail: args?.isIdentifierEmail ?? true,
              initialCooldownSeconds: args?.initialCooldownSeconds ?? 0,
              mode: ConfirmEmailMode.registration,
            );
          },
        ),
        GoRoute(
          path: forgotPasswordPath,
          name: 'forgetpass',
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: forgotPasswordAliasPath,
          name: 'forgotPassword',
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: resetPasswordPath,
          name: 'resetPassword',
          builder: (context, state) {
            final args = state.extra is ResetPasswordRouteArgs
                ? state.extra as ResetPasswordRouteArgs
                : null;
            return ResetPasswordScreen(
              initialCode: args?.code ?? state.uri.queryParameters['code'],
              initialEmail: args?.email ?? state.uri.queryParameters['email'],
              initialCooldownSeconds: args?.initialCooldownSeconds ?? 0,
            );
          },
        ),
        GoRoute(
          path: confirmEmailChangePath,
          name: 'confirmEmailChange',
          builder: (context, state) => ConfirmEmailScreen(
            initialCode: state.uri.queryParameters['code'],
            mode: ConfirmEmailMode.emailChange,
          ),
        ),
        GoRoute(
          path: completeProfilePath,
          name: 'completeProfile',
          builder: (context, state) => const CompleteProfileScreen(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return _UserRoleShellWrapper(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: coursesPath,
                  name: 'courses',
                  builder: (context, state) =>
                      coursesBuilder?.call(context) ?? const CoursesScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: archivedCoursesPath,
                  name: 'archivedCourses',
                  builder: (context, state) =>
                      archivedBuilder?.call(context) ??
                      const ArchivedCoursesScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: calendarPath,
                  name: 'calendar',
                  builder: (context, state) =>
                      calendarBuilder?.call(context) ?? const CalendarScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: profilePath,
                  name: 'profile',
                  builder: (context, state) =>
                      profileBuilder?.call(context) ?? const ProfileScreen(),
                ),
              ],
            ),
          ],
        ),
        ShellRoute(
          builder: (context, state, child) {
            return _AdminRoleShellWrapper(child: child);
          },
          routes: [
            GoRoute(
              path: adminPath,
              name: 'admin',
              builder: (context, state) =>
                  adminBuilder?.call(context) ?? const AdminPlaceholderScreen(),
            ),
          ],
        ),
        GoRoute(
          path: settingsPath,
          name: 'settings',
          builder: (context, state) =>
              settingsBuilder?.call(context) ??
              const SettingsPlaceholderScreen(isStandalone: true),
        ),
        GoRoute(
          path: notificationsPath,
          name: 'notifications',
          builder: (context, state) => const NotificationsScreen(),
        ),
        GoRoute(
          path: changeEmailPath,
          name: 'changeEmail',
          builder: (context, state) => const ChangeEmailScreen(),
        ),
        GoRoute(
          path: changePasswordPath,
          name: 'changePassword',
          builder: (context, state) => const ChangePasswordScreen(),
        ),
        GoRoute(
          path: courseDetailPath,
          name: 'courseDetail',
          builder: (context, state) => CourseWorkspaceScreen(
            courseId: state.pathParameters['courseId'] ?? '',
            isArchivedHint: state.extra is bool ? state.extra as bool : null,
          ),
        ),
        GoRoute(
          path: attachmentPreviewPath,
          name: 'attachmentPreview',
          builder: (context, state) {
            final courseId = state.pathParameters['courseId'] ?? '';
            final args = state.extra is AttachmentViewerArgs
                ? state.extra as AttachmentViewerArgs
                : null;
            if (args == null) {
              return CourseWorkspaceScreen(courseId: courseId);
            }
            return SecureAttachmentViewerScreen(args: args);
          },
        ),
        GoRoute(
          path: mediaPlayerPath,
          name: 'mediaPlayer',
          builder: (context, state) {
            final courseId = state.pathParameters['courseId'] ?? '';
            final args = state.extra is MediaPlayerArgs
                ? state.extra as MediaPlayerArgs
                : null;
            if (args == null) {
              return CourseWorkspaceScreen(courseId: courseId);
            }
            return MediaPlayerScreen(args: args);
          },
        ),
        GoRoute(
          path: assignmentSubmissionsPath,
          name: 'assignmentSubmissions',
          builder: (context, state) {
            final courseId = state.pathParameters['courseId'] ?? '';
            final assignmentId = state.pathParameters['assignmentId'] ?? '';
            final args = state.extra is AssignmentSubmissionsRouteArgs
                ? state.extra as AssignmentSubmissionsRouteArgs
                : null;
            return AssignmentSubmissionsScreen(
              courseId: courseId,
              assignmentId: assignmentId,
              initialCourse: args?.course,
              initialAssignment: args?.assignment,
            );
          },
        ),
        GoRoute(
          path: quizTakePath,
          name: 'quizTake',
          builder: (context, state) {
            final courseId = state.pathParameters['courseId'] ?? '';
            final quizId = state.pathParameters['quizId'] ?? '';
            final args = state.extra is QuizTakeRouteArgs
                ? state.extra as QuizTakeRouteArgs
                : null;
            return QuizTakeScreen(
              courseId: courseId,
              quizId: quizId,
              initialCourse: args?.course,
              initialQuiz: args?.quiz,
            );
          },
        ),
        GoRoute(
          path: quizSubmissionsPath,
          name: 'quizSubmissions',
          builder: (context, state) {
            final courseId = state.pathParameters['courseId'] ?? '';
            final quizId = state.pathParameters['quizId'] ?? '';
            final args = state.extra is QuizSubmissionsRouteArgs
                ? state.extra as QuizSubmissionsRouteArgs
                : null;
            return QuizSubmissionsScreen(
              courseId: courseId,
              quizId: quizId,
              initialCourse: args?.course,
              initialQuiz: args?.quiz,
            );
          },
        ),
        GoRoute(
          path: liveSessionRoomPath,
          name: 'liveSessionRoom',
          builder: (context, state) {
            final courseId = state.pathParameters['courseId'] ?? '';
            final sessionId = state.pathParameters['sessionId'] ?? '';
            final args = state.extra is LiveSessionRoomRouteArgs
                ? state.extra as LiveSessionRoomRouteArgs
                : null;
            return LiveSessionRoomScreen(
              courseId: courseId,
              sessionId: sessionId,
              initialCourse: args?.course,
              initialSession: args?.session,
            );
          },
        ),
        GoRoute(
          path: courseTabPath,
          name: 'courseTab',
          builder: (context, state) => CourseWorkspaceScreen(
            courseId: state.pathParameters['courseId'] ?? '',
            initialTab: CourseWorkspaceTab.fromRouteSegment(
              state.pathParameters['tab'],
            ),
            isArchivedHint: state.extra is bool ? state.extra as bool : null,
          ),
        ),
        ...extraRoutes,
      ],
    );
  }

  /// Safely navigates to a route payload carried by a local/push notification
  /// or incoming deep link, preserving query parameters and debouncing 1500ms.
  static void navigateFromDeepLink(String? rawRoute) {
    final trimmed = rawRoute?.trim();
    if (trimmed == null || trimmed.isEmpty) return;

    final parsed = Uri.tryParse(trimmed);
    final normalizedPath = RbacGuard.normalizePath(parsed?.path ?? trimmed)
        .toLowerCase();
    final target = (parsed != null && parsed.hasQuery)
        ? Uri(
            path: normalizedPath,
            queryParameters: parsed.queryParameters,
          ).toString()
        : normalizedPath;

    final now = DateTime.now();
    if (_lastDeepLinkTarget == target &&
        _lastDeepLinkAt != null &&
        now.difference(_lastDeepLinkAt!) < const Duration(milliseconds: 1500)) {
      return;
    }
    _lastDeepLinkTarget = target;
    _lastDeepLinkAt = now;

    router.go(target);
  }

  /// Backwards-compatible alias for notification deep-link calls.
  static void navigateFromNotificationRoute(String? rawRoute) =>
      navigateFromDeepLink(rawRoute);
}

class _UserRoleShellWrapper extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const _UserRoleShellWrapper({required this.navigationShell});

  Future<void> _confirmLogout(BuildContext context) async {
    await AppDialog.confirmLogout(
      context,
      onConfirmed: () {
        if (!context.mounted) return;
        if (sl.isRegistered<ISessionController>()) {
          sl<ISessionController>().requestLogout();
        } else {
          context.read<AuthBloc>().add(const AuthLogoutRequested());
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    final navItems = [
      GlassNavigationItem(
        icon: AppIcons.courses,
        activeIcon: AppIcons.coursesFill,
        label: l10n.navCourses,
      ),
      GlassNavigationItem(
        icon: AppIcons.archived,
        activeIcon: AppIcons.archivedFill,
        label: l10n.navArchived,
      ),
      GlassNavigationItem(
        icon: AppIcons.calendar,
        activeIcon: AppIcons.calendarFill,
        label: l10n.navCalendar,
      ),
      GlassNavigationItem(
        icon: AppIcons.profile,
        activeIcon: AppIcons.profileFill,
        label: l10n.navProfile,
      ),
    ];

    NotificationsBloc? notificationsBloc;
    try {
      notificationsBloc = context.read<NotificationsBloc>();
    } catch (_) {
      notificationsBloc = sl.isRegistered<NotificationsBloc>()
          ? sl<NotificationsBloc>()
          : null;
    }

    return _SessionHydratorScope(
      child: MainAppShell(
        navigationShell: navigationShell,
        items: navItems,
        topBarActions: [
          if (notificationsBloc != null)
            NotificationBellButton(
              bloc: notificationsBloc,
              onPressed: () => context.push(AppRouter.notificationsPath),
            )
          else
            IconButton(
              icon: const Icon(AppIcons.notifications, size: 20),
              tooltip: l10n.notifications,
              onPressed: () {
                SnackBarUtils.showInfo(context, l10n.notifications);
              },
            ),
        ],
        sidebarFooter: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                leading: Icon(
                  AppIcons.logout,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  l10n.logout,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () => _confirmLogout(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminRoleShellWrapper extends StatelessWidget {
  final Widget child;

  const _AdminRoleShellWrapper({required this.child});

  Future<void> _confirmLogout(BuildContext context) async {
    await AppDialog.confirmLogout(
      context,
      onConfirmed: () {
        if (!context.mounted) return;
        if (sl.isRegistered<ISessionController>()) {
          sl<ISessionController>().requestLogout();
        } else {
          context.read<AuthBloc>().add(const AuthLogoutRequested());
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return _SessionHydratorScope(
      child: AdminAppShell(
        onSettingsTap: () => context.push(AppRouter.settingsPath),
        onLogoutTap: () => _confirmLogout(context),
        child: child,
      ),
    );
  }
}

class _SessionHydratorScope extends StatelessWidget {
  final Widget child;

  const _SessionHydratorScope({required this.child});

  @override
  Widget build(BuildContext context) {
    AuthBloc? authBloc;
    try {
      authBloc = context.read<AuthBloc>();
    } catch (_) {
      authBloc = sl.isRegistered<AuthBloc>() ? sl<AuthBloc>() : null;
    }
    if (authBloc == null) {
      return child;
    }

    return BlocSelector<AuthBloc, AuthState, ({String? userId, bool isAdmin})>(
      bloc: authBloc,
      selector: (state) =>
          (userId: state.session?.userId, isAdmin: state.isAdmin),
      builder: (_, info) => _AuthenticatedSessionHydrator(
        userId: info.userId,
        isAdmin: info.isAdmin,
        child: child,
      ),
    );
  }
}

/// Triggers non-blocking post-boot profile & notifications hydration once per
/// authenticated `userId` shell entry so web edits sync and `.NET`
/// `OnTokenValidated` checks revoked/locked accounts promptly without delaying
/// cold boot.
class _AuthenticatedSessionHydrator extends StatefulWidget {
  final String? userId;
  final bool isAdmin;
  final Widget child;

  const _AuthenticatedSessionHydrator({
    required this.userId,
    required this.isAdmin,
    required this.child,
  });

  @override
  State<_AuthenticatedSessionHydrator> createState() =>
      _AuthenticatedSessionHydratorState();
}

class _AuthenticatedSessionHydratorState
    extends State<_AuthenticatedSessionHydrator> {
  String? _lastHydratedUserId;

  @override
  void initState() {
    super.initState();
    _hydrateIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _AuthenticatedSessionHydrator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userId != oldWidget.userId ||
        widget.isAdmin != oldWidget.isAdmin) {
      _hydrateIfNeeded();
    }
  }

  void _hydrateIfNeeded() {
    final uid = widget.userId?.trim() ?? '';
    if (uid.isEmpty) {
      _lastHydratedUserId = null;
      if (sl.isRegistered<NotificationsBloc>()) {
        sl<NotificationsBloc>().add(const NotificationsResetRequested());
      }
      return;
    }
    if (uid == _lastHydratedUserId) return;
    _lastHydratedUserId = uid;
    if (sl.isRegistered<GetUserProfileUseCase>()) {
      unawaited(sl<GetUserProfileUseCase>()(forceRefresh: false));
    }
    // Admin sessions are locked out of user notifications endpoints by
    // AdminApiLockInterceptor; hydrate NotificationsBloc only for non-Admins.
    if (!widget.isAdmin && sl.isRegistered<NotificationsBloc>()) {
      sl<NotificationsBloc>().add(
        const NotificationsLoadRequested(forceRefresh: true, silent: true),
      );
    }
    if (sl.isRegistered<FcmPushCoordinator>()) {
      unawaited(
        sl<FcmPushCoordinator>().syncTokenForSession(
          userId: uid,
          isAdmin: widget.isAdmin,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
