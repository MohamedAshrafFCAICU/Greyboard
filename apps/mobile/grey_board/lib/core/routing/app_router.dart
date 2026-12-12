import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/home/presentation/screens/home_placeholder_screen.dart';
import '../../features/home/presentation/screens/settings_placeholder_screen.dart';
import '../shell/main_app_shell.dart';
import '../widgets/rbac_guard.dart';

/// Application routing hub backed by [GoRouter].
///
/// Features:
/// - Testable [createRouter] factory alongside the default singleton [router].
/// - 2-tab [StatefulShellRoute.indexedStack] (`/home` & `/settings`).
/// - Pure static [computeRedirect] hook with [RbacGuard.normalizePath]
///   path-traversal defense.
/// - Safe `onException` fallback to `/home` for unknown deep links.
/// - Debounced [navigateFromNotificationRoute] for OS notification taps.
class AppRouter {
  static const String homePath = '/home';
  static const String settingsPath = '/settings';

  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter? _router;
  static DateTime? _lastDeepLinkAt;
  static String? _lastDeepLinkTarget;

  static GoRouter get router => _router ??= createRouter();

  /// Replaces the active singleton router (useful in widget/integration tests).
  @visibleForTesting
  static void setRouter(GoRouter customRouter) {
    _router = customRouter;
  }

  /// Pure redirect evaluator that normalizes paths defensively before running
  /// any auth or RBAC checks. Extend this function when adding auth routes.
  static String? computeRedirect({
    required String rawPath,
    bool isAuthenticated = true,
    Set<String> protectedPrefixes = const {},
    String loginPath = '/login',
  }) {
    final normalized = RbacGuard.normalizePath(rawPath);
    if (normalized == '/') {
      return homePath;
    }
    if (!isAuthenticated &&
        protectedPrefixes.any(
          (prefix) => normalized == prefix || normalized.startsWith('$prefix/'),
        )) {
      return loginPath;
    }
    return null;
  }

  /// Creates a configured [GoRouter] instance.
  static GoRouter createRouter({
    String initialLocation = homePath,
    Listenable? refreshListenable,
    GlobalKey<NavigatorState>? navigatorKey,
    WidgetBuilder? homeBuilder,
    WidgetBuilder? settingsBuilder,
    List<RouteBase> extraRoutes = const [],
  }) {
    return GoRouter(
      navigatorKey: navigatorKey ?? rootNavigatorKey,
      initialLocation: initialLocation,
      refreshListenable: refreshListenable,
      redirect: (_, state) => computeRedirect(rawPath: state.uri.path),
      onException: (_, state, router) {
        debugPrint('AppRouter: Unknown route "${state.uri}", falling back.');
        router.go(homePath);
      },
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainAppShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: homePath,
                  name: 'home',
                  builder: (context, state) =>
                      homeBuilder?.call(context) ??
                      const HomePlaceholderScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: settingsPath,
                  name: 'settings',
                  builder: (context, state) =>
                      settingsBuilder?.call(context) ??
                      const SettingsPlaceholderScreen(),
                ),
              ],
            ),
          ],
        ),
        ...extraRoutes,
      ],
    );
  }

  /// Safely navigates to a route payload carried by a local or push notification,
  /// with path normalization and 600ms duplicate-tap debouncing.
  static void navigateFromNotificationRoute(String? rawRoute) {
    final trimmed = rawRoute?.trim();
    if (trimmed == null || trimmed.isEmpty) return;

    final normalized = RbacGuard.normalizePath(trimmed);
    final now = DateTime.now();
    if (_lastDeepLinkTarget == normalized &&
        _lastDeepLinkAt != null &&
        now.difference(_lastDeepLinkAt!) < const Duration(milliseconds: 600)) {
      return;
    }
    _lastDeepLinkTarget = normalized;
    _lastDeepLinkAt = now;

    router.go(normalized);
  }
}
