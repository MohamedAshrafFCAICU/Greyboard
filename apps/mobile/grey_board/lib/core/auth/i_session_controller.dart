import 'package:equatable/equatable.dart';

/// Pure-Dart read-only snapshot of the active authenticated session exposed
/// across feature boundaries without importing `features/auth` presentation.
class SessionOverview extends Equatable {
  final String userId;
  final String fullName;
  final String email;
  final String role;
  final bool isAuthenticated;
  final bool isAdmin;
  final bool isLoggingOut;

  const SessionOverview({
    this.userId = '',
    this.fullName = '',
    this.email = '',
    this.role = 'User',
    this.isAuthenticated = false,
    this.isAdmin = false,
    this.isLoggingOut = false,
  });

  static const SessionOverview empty = SessionOverview();

  @override
  List<Object?> get props => [
    userId,
    fullName,
    email,
    role,
    isAuthenticated,
    isAdmin,
    isLoggingOut,
  ];
}

/// Cross-feature session facade allowing `profile`, `home`, `admin`, and
/// core shells to observe session metadata and trigger logout without
/// importing `AuthBloc`, `AuthEvent`, or `AuthState`.
abstract class ISessionController {
  SessionOverview get current;

  Stream<SessionOverview> get stream;

  void requestLogout();
}
