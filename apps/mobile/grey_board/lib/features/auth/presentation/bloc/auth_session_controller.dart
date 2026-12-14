import '../../../../core/auth/i_session_controller.dart';
import 'auth_bloc.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Adapts [AuthBloc] to the core [ISessionController] contract so non-auth
/// features can observe session metadata and request logout cleanly.
class AuthSessionController implements ISessionController {
  final AuthBloc _authBloc;

  const AuthSessionController(this._authBloc);

  @override
  SessionOverview get current => _mapState(_authBloc.state);

  @override
  Stream<SessionOverview> get stream =>
      _authBloc.stream.map(_mapState).distinct();

  @override
  void requestLogout() {
    _authBloc.add(const AuthLogoutRequested());
  }

  static SessionOverview _mapState(AuthState state) {
    final session = state.session;
    return SessionOverview(
      userId: session?.userId ?? '',
      fullName: session?.userFullName ?? '',
      email: session?.email ?? '',
      role: session?.role ?? 'User',
      isAuthenticated: state.isAuthenticated,
      isAdmin: state.isAdmin,
      isLoggingOut: state.isSubmitting && state.isAuthenticated,
    );
  }
}
